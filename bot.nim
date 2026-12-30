import std/[asyncdispatch, strformat, times]
import types, api, socket, stealth
import mini_ia

var contasNoProcesso = 0  ## contas criadas neste processo (medida real)

type
  BotInstance* = ref object
    config*: AccountConfig
    api*: GameApiClient
    socket*: SigmaSocketClient
    status*: BotAccountStatus
    running*: bool
    ia*: MiniIaSigma            ## especialista persistente desta conta
    falhasLoginRecentes*: float
    loginsOkRecentes*: float
    ultimaLatenciaLoginMs*: float
    pendente*: bool             ## espera anterior aguardando resultado
    medidasPendentes*: MedidasSigma

proc medidasAtuais(self: BotInstance): MedidasSigma =
  medidasDeCicloSigma(self.falhasLoginRecentes,
                      self.ultimaLatenciaLoginMs,
                      self.loginsOkRecentes,
                      contasNoProcesso.float)

proc fecharCiclo(self: BotInstance, funcionou: bool) =
  ## Resultado real do ciclo apos a espera ajustada (molde template):
  ## registrarResultado com o mesmo vetor da decisao, uma vez so.
  if self.pendente:
    self.ia.registrarResultado(self.medidasPendentes, funcionou)
    self.pendente = false
  self.falhasLoginRecentes *= 0.8
  self.loginsOkRecentes *= 0.8
  if funcionou: self.loginsOkRecentes += 1.0
  else: self.falhasLoginRecentes += 1.0

proc newBotInstance*(config: AccountConfig): BotInstance =
  new(result)
  contasNoProcesso.inc()
  result.ia = novaMiniIaSigma()
  result.config = config
  result.api = newGameApiClient(config.credentials.token, config.userAgent)
  result.socket = newSigmaSocketClient()
  result.status = BotAccountStatus(
    id: config.id,
    alias: config.name,
    trainerName: config.name,
    bindIp: config.bindIp,
    outboundIp: if config.bindIp.len > 0: config.bindIp else: "SEU_IP_DA_VPS",
    level: 0,
    hp: 0,
    maxHp: 0,
    hpPercent: 0.0,
    gold: 0,
    goldFound: 0,
    diamonds: 0,
    xp: 0,
    xpIntoLevel: 0,
    xpToNextLevel: 0,
    xpPercent: 0.0,
    xpPerHour: 0.0,
    trainerXpGained: 0,
    kills: 0,
    killsPerMin: 0.0,
    captures: 0,
    shinies: 0,
    mapSlug: config.settings.huntSlug,
    mapName: config.settings.huntSlug,
    strategy: config.settings.strategy,
    inGame: false,
    inHunt: false,
    autoHuntActive: false,
    vipActive: false,
    vipExpiringSoon: false,
    leaderName: "",
    leaderLevel: 0,
    leaderHp: 0,
    leaderMaxHp: 0,
    leaderShiny: false,
    wildTarget: "",
    wildLevel: 0,
    wildHp: 0,
    wildMaxHp: 0,
    wildShiny: false,
    bestiaryCurrentKills: 0,
    bestiaryTargetKills: config.settings.bestiaryTargetKills,
    bestiaryTotalKills: 0,
    bestiaryCompletedCount: 0,
    bestiaryPendingCount: 0,
    teamSize: 0,
    connectedAt: 0,
    updatedAt: (epochTime() * 1000).int64,
    lastAction: "Iniciando sessão...",
    lastError: ""
  )
  result.running = false

proc logConsoleSummary*(self: BotInstance) =
  let st = self.status
  let vipStr = if st.vipActive: "VIP ATIVO" else: "SEM VIP"
  let connStr = if st.inGame: "CONECTADO" else: "CONECTANDO"

  echo fmt"[{self.config.id}: {st.trainerName} (Nv. {st.level}) │ IP: {st.outboundIp}] [ {connStr} ] [ {vipStr} ]"
  echo fmt"  🗺️  Rota: {st.mapSlug} │ ❤️  Vida: {st.hp}/{st.maxHp} │ ⚔️  Kills: {st.kills} ({st.killsPerMin:.1f}/m) │ ⚡ XP/h: {st.xpPerHour:.0f} │ 🎯 Caps: {st.captures}"
  echo fmt"  💰 Ouro: {st.gold} gp ({st.goldFound} gp) │ 💎 Diamantes: {st.diamonds} │ XP: {st.xpIntoLevel}/{st.xpToNextLevel} ({st.xpPercent:.1f}%)"
  echo fmt"  📝 Ação: {st.lastAction}"

proc run*(self: BotInstance) {.async.} =
  self.running = true

  while self.running:
    var token = self.api.accessToken
    if token.len == 0 and self.config.credentials.email.len > 0 and self.config.credentials.password.len > 0:
      let t0 = epochTime()
      let (tok, err) = await self.api.login(self.config.credentials.email, self.config.credentials.password)
      self.ultimaLatenciaLoginMs = (epochTime() - t0) * 1000.0
      if tok.len > 0:
        token = tok
        self.status.lastError = ""
        self.status.lastAction = "Login realizado com sucesso! Obtendo ticket..."
      else:
        self.fecharCiclo(funcionou = false)
        self.status.lastError = err
        let m = self.medidasAtuais()
        let espera = self.ia.esperaReconexaoMs(m)
        self.status.lastAction = fmt"Erro: {err} (tentando em {espera div 1000}s)"
        self.logConsoleSummary()
        self.medidasPendentes = m
        self.pendente = true
        await sleepAsync(espera)
        continue

    if token.len > 0:
      try:
        let ticket = await self.api.getTicket()
        if ticket.len > 0:
          let connected = await self.socket.connect(ticket)
          if connected:
            # Login+ticket+socket ok: a espera anterior funcionou.
            self.fecharCiclo(funcionou = true)
            self.status.inGame = true
            self.status.connectedAt = (epochTime() * 1000).int64
            self.status.lastAction = "Conectado ao WebSocket autoritativo."
            self.logConsoleSummary()

            while self.running and self.socket.isConnected:
              let msg = await self.socket.readMessage()
              if msg.len == 0: break
              # Process incoming JSON messages
          else:
            self.fecharCiclo(funcionou = false)
            self.status.lastError = "Falha ao conectar no WebSocket"
            self.status.lastAction = "Erro: falha ao conectar no WebSocket"
            self.logConsoleSummary()
        else:
          self.fecharCiclo(funcionou = false)
          self.status.lastError = "Ticket vazio"
          self.status.lastAction = "Erro: ticket vazio"
          self.logConsoleSummary()
      except CatchableError as e:
        self.fecharCiclo(funcionou = false)
        self.status.lastError = e.msg
        self.status.lastAction = fmt"Erro: {e.msg}"
        self.logConsoleSummary()

    self.status.inGame = false
    # Mini IA persistente ajusta a base da reconexao com medidas reais
    # (sem dados: 30s, como antes); o resultado do proximo ciclo de
    # login/conexao fecha o aprendizado com este mesmo vetor.
    let m = self.medidasAtuais()
    let reconnDelay = applyJitter(self.ia.esperaReconexaoMs(m), 0.15)
    self.medidasPendentes = m
    self.pendente = true
    await sleepAsync(reconnDelay)
