## Mini IA especialista do bot-sigma-nim: entende somente deste
## programa, nao conversa e nao sabe do mundo. Ela ajusta
## a espera de reconexao apos queda da sessao, dentro do limite
## 15000..90000 ms (padrao 30000 sem dados).
##
## Pesos ternarios -1/0/+1 (1,58 bit estilo BitNet), empacotados
## 5 por byte; inferencia e soma/subtracao. O aprendizado usa
## pesos-sombra float e requantiza: ajuste que funcionou reforca
## o peso, o que nao funcionou enfraquece. Nenhuma regra do
## programa muda: so o parametro interno acima, com limite.

import std/[math, os, strutils, times]

const
  AjusteBase* = 30000
  AjusteMinimo* = 15000
  AjusteMaximo* = 90000
  AjustePasso* = 10000
  NumMedidas* = 4

type
  MedidasSigma* = object
    falhasLogin*: float  ## falhas recentes de login/ticket
    latenciaLoginMs*: float  ## latencia do login em ms
    loginsOk*: float  ## logins recentes com sucesso
    contasAtivas*: float  ## contas ativas no processo
  MiniIaSigma* = object
    sombra: array[NumMedidas, float]
    pesos*: array[NumMedidas, int]  ## ternarios: -1, 0 ou +1
    caminhoLog*: string  ## log legivel do aprendizado ("" desliga)

proc carregarLog*(ia: var MiniIaSigma)
proc gravarLog(ia: MiniIaSigma, m: MedidasSigma, funcionou: bool)

proc novaMiniIaSigma*(caminhoLog = "mini_ia.log"): MiniIaSigma =
  ## Pesos iniciais de especialista deste programa.
  result.pesos = [1, 1, -1, 0]
  for i in 0 ..< NumMedidas:
    result.sombra[i] = result.pesos[i].float
  result.caminhoLog = caminhoLog
  result.carregarLog()

proc vetor(m: MedidasSigma): array[NumMedidas, float] =
  ## Medidas internas normalizadas 0..1 pela referencia de cada uma.
  [
    clamp(m.falhasLogin / 5.0, 0.0, 1.0),
    clamp(m.latenciaLoginMs / 3000.0, 0.0, 1.0),
    clamp(m.loginsOk / 3.0, 0.0, 1.0),
    clamp(m.contasAtivas / 4.0, 0.0, 1.0),
  ]

proc esperaReconexaoMs*(ia: MiniIaSigma, m: MedidasSigma,
                 base = AjusteBase): int =
  ## Ajuste com limite explicito; sem dados (medidas zeradas)
  ## devolve a base, preservando o comportamento atual.
  let x = vetor(m)
  var soma = 0.0
  for i in 0 ..< NumMedidas:
    soma += ia.pesos[i].float * x[i]  # soma/subtracao, sem multiplicar peso
  clamp(base + int(soma * AjustePasso.float), AjusteMinimo, AjusteMaximo)

proc registrarResultado*(ia: var MiniIaSigma, m: MedidasSigma,
                         funcionou: bool) =
  ## Aprende com o resultado do ajuste e requantiza para ternario.
  let x = vetor(m)
  let sinal = if funcionou: 1.0 else: -1.0
  for i in 0 ..< NumMedidas:
    if ia.pesos[i] != 0:
      ia.sombra[i] += 0.2 * sinal * ia.pesos[i].float * x[i]
    else:
      ia.sombra[i] += 0.2 * sinal * x[i]
    ia.sombra[i] = clamp(ia.sombra[i], -1.5, 1.5)
    ia.pesos[i] = if ia.sombra[i] > 0.33: 1
                  elif ia.sombra[i] < -0.33: -1
                  else: 0
  ia.gravarLog(m, funcionou)

proc medidasDeCicloSigma*(falhasLogin, latenciaLoginMs, loginsOk,
                          contasAtivas: float): MedidasSigma =
  ## Medidas reais do loop de login/reconexao (bot.nim). Sinal do
  ## ciclo: login+ticket+socket conectados apos a espera = bom;
  ## login, ticket ou socket falhando = ruim.
  MedidasSigma(falhasLogin: falhasLogin, latenciaLoginMs: latenciaLoginMs,
               loginsOk: loginsOk, contasAtivas: contasAtivas)

proc empacotarTernario*(pesos: openArray[int]): seq[byte] =
  ## Pesos -1/0/+1 empacotados 5 por byte (base 3, 1,6 bit/peso).
  var i = 0
  while i < pesos.len:
    var valor = 0
    var mult = 1
    for j in 0 ..< 5:
      if i + j < pesos.len:
        valor += (clamp(pesos[i + j], -1, 1) + 1) * mult
      mult *= 3
    result.add(byte(valor))
    i += 5

proc desempacotarTernario*(bytes: openArray[byte],
                           quantidade: int): seq[int] =
  for n in 0 ..< quantidade:
    var valor = int(bytes[n div 5])
    for _ in 0 ..< (n mod 5): valor = valor div 3
    result.add(valor mod 3 - 1)

proc pesosEmpacotados*(ia: MiniIaSigma): seq[byte] =
  empacotarTernario(ia.pesos)

proc hexDe(bytes: openArray[byte]): string =
  const digitos = "0123456789abcdef"
  for b in bytes:
    result.add(digitos[int(b) div 16])
    result.add(digitos[int(b) mod 16])

proc carregarLog*(ia: var MiniIaSigma) =
  ## Rele o log e retoma os pesos da ultima linha valida.
  ## Ausente ou corrompido: mantem os pesos iniciais, sem crash.
  ## Apagar o arquivo zera o aprendizado.
  if ia.caminhoLog.len == 0 or not fileExists(ia.caminhoLog): return
  var achou = false
  var pesos: seq[int]
  try:
    for linha in lines(ia.caminhoLog):
      let pos = linha.find("pesos=")
      if pos < 0: continue
      let hex = linha[pos + 6 .. ^1].strip()
      if hex.len == 0 or hex.len mod 2 != 0: continue
      var bytes: seq[byte]
      var ok = true
      var i = 0
      while i < hex.len:
        try: bytes.add(byte(parseHexInt(hex[i .. i + 1])))
        except ValueError: ok = false; break
        i += 2
      if not ok or bytes.len * 5 < NumMedidas: continue
      let lidos = desempacotarTernario(bytes, NumMedidas)
      var valido = true
      for p in lidos:
        if p < -1 or p > 1: valido = false
      if valido:
        pesos = lidos
        achou = true
  except IOError, OSError:
    return
  if achou:
    for i in 0 ..< NumMedidas:
      ia.pesos[i] = pesos[i]
      ia.sombra[i] = pesos[i].float

proc gravarLog(ia: MiniIaSigma, m: MedidasSigma, funcionou: bool) =
  ## Anexa uma linha legivel por aprendizado: IA ou programador
  ## le depois e a mini IA nao perde o que coletou ao reiniciar.
  ## So medidas internas normalizadas, sem segredo nem conta.
  if ia.caminhoLog.len == 0: return
  let x = vetor(m)
  var entradas: seq[string]
  for v in x: entradas.add(formatFloat(v, ffDecimal, 3))
  let linha = "ts=" & $int(epochTime()) &
    " entradas=" & entradas.join(",") &
    " ajuste=" & $ia.esperaReconexaoMs(m) &
    " resultado=" & (if funcionou: "bom" else: "ruim") &
    " pesos=" & hexDe(ia.pesosEmpacotados())
  try:
    let f = open(ia.caminhoLog, fmAppend)
    f.writeLine(linha)
    f.close()
  except IOError, OSError:
    discard  # log nunca derruba o programa
