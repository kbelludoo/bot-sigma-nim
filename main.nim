import std/[asyncdispatch, json, os, strutils, strformat]
import types, bot, dashboard, stealth

const DefaultAccountsExample = staticRead("accounts.example.json")

proc startBots(configs: seq[AccountConfig]): Future[seq[BotInstance]] {.async.} =
  result = @[]
  for i, cfg in configs:
    if i > 0:
      let delayMs = applyJitter(6000, 0.25)
      echo fmt"🛡️  [Anti-Ban] Pausa orgânica de {delayMs}ms antes de conectar a próxima conta..."
      await sleepAsync(delayMs)
    echo fmt"Iniciando bot em runtime Nim nativo: {cfg.name} ({cfg.id})"
    let b = newBotInstance(cfg)
    asyncCheck b.run()
    result.add(b)

proc main() {.async.} =
  echo "================================================================================"
  echo "       ⚡ SIGMA PROJECT NATIVE NIM MULTI-BOT (ZERO-GC & ULTRA-PERFORMANCE) ⚡ "
  echo "================================================================================"

  let configPath = "accounts.json"
  var content = ""
  if fileExists(configPath):
    content = readFile(configPath)
  else:
    echo "⚠️ Arquivo accounts.json não encontrado. Criando template padrão..."
    writeFile(configPath, DefaultAccountsExample)
    content = DefaultAccountsExample

  let rootJson = parseJson(content)
  var allConfigs: seq[AccountConfig] = @[]
  if rootJson.kind == JArray:
    for item in rootJson:
      allConfigs.add(parseAccountConfig(item))

  let targetAcc = getEnv("ACCOUNT", "")
  var activeConfigs: seq[AccountConfig] = @[]
  for cfg in allConfigs:
    if not cfg.enabled and cfg.id != targetAcc:
      continue
    if targetAcc.len > 0 and cfg.id != targetAcc:
      continue
    activeConfigs.add(cfg)

  if activeConfigs.len == 0:
    echo "⚠️ Nenhuma conta com 'enabled: true' encontrada em accounts.json."

  let bots = await startBots(activeConfigs)

  var port = 3002
  let portEnv = getEnv("PORT", "3002")
  try:
    port = parseInt(portEnv)
  except ValueError:
    port = 3002

  let webServer = newWebServer(bots, port)
  asyncCheck webServer.start()

  echo fmt"🌐 [Web Server] Sigma Nim API ativa em http://0.0.0.0:{port}"

when isMainModule:
  waitFor main()
  runForever()
