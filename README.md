# bot-sigma-nim ⚡

Automação autônoma nativa para **Sigma Project Online** reescrita 100% em **Nim 2.2** com modelo de gerenciamento de memória ORC (`--mm:orc`), zero overhead de Garbage Collector e ultra-baixo consumo de memória RAM.

## 🚀 Destaques da Arquitetura Nim
- **100% Paridade de Heurística e Métricas**: Compatível com as métricas JSON de telemetria expostas na porta padrão (`3002`) sob `/api/status`.
- **Motor Anti-Detecção com Pacing e Jitter Orgânico**: Variação randômica de $\pm 20\%$ nos intervalos de caça e ações para evitar assinaturas temporais determinísticas.
- **Operação 24/7 Contínua sem Pausas Forçadas**: Otimizado para jogabilidade de idle contínua.
- **Protocolo de Sessão Autoritativo**: Autenticação REST `/auth/login`, aquisição de ticket `/game/ticket` e conexão com WebSocket de combate e eventos.
- **Consumo de Memória Extremamente Reduzido**: Binário estático e compacto compilado via Zig toolchain.

## 📦 Compilação
```bash
nim c --os:linux --cpu:amd64 --gcc.exe:zigcc-linux-gnu.bat --gcc.linkerexe:zigcc-linux-gnu.bat -d:ssl -d:release -o:bot-sigma-linux-nim main.nim
```

## ⚙️ Configuração
Copie `accounts.example.json` para `accounts.json` e insira suas credenciais:
```json
[
  {
    "id": "acc1",
    "name": "kbelludoo",
    "enabled": true,
    "email": "user@exemplo.com",
    "password": "senha-segura",
    "huntSlug": "auto",
    "autoHunt": true,
    "autoCatch": true,
    "autoHeal": true,
    "autoDaily": true
  }
]
```

## Mini IA especialista neste programa

Este programa tem uma mini IA dentro dele (`mini_ia.nim`), especialista somente nele: nao conversa, nao sabe do mundo e nao muda nenhuma regra do programa. Ela le medidas internas e ajusta a espera de reconexao apos queda da sessao, dentro do limite 15000..90000 ms (padrao 30000 sem dados, comportamento atual preservado). Pesos ternarios -1/0/+1 (1,58 bit, empacotados 5 por byte), inferencia por soma/subtracao e aprendizado com o resultado do ajuste (`registrarResultado`). Teste: `nim c --mm:orc -d:release -r testar_mini_ia.nim`.

**Log da mini IA:** cada aprendizado anexa uma linha legível em
`mini_ia.log` (caminho parametrizável em `novaMiniIa*(caminhoLog)`):
`ts=<epoch> entradas=<csv> ajuste=<saida> resultado=bom|ruim pesos=<hex ternário>`.
Ao abrir, a mini IA relê o log e retoma os pesos da última linha
válida, sem perder o que coletou; apagar o arquivo zera o aprendizado.

**Aprendizado no loop:** em `bot.nim` a instancia e persistente por conta e o sinal e real: login+ticket+socket conectados apos a espera = `bom`, falha de login, ticket ou socket = `ruim`, com medidas reais (falhas/logins ok recentes com decaimento, latencia do login, contas no processo); sem dados a espera segue 30s.
