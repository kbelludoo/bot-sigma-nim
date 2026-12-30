## Teste da mini IA do bot-sigma-nim: empacotamento ternario,
## limite do ajuste e aprendizado mudando a saida.
import std/[os, strutils]
import std/unittest
import mini_ia

suite "mini IA bot-sigma-nim":
  test "empacotamento ternario 5 por byte sem erro":
    var pesos: seq[int]
    for i in 0 ..< 20: pesos.add((i mod 3) - 1)
    let bytes = empacotarTernario(pesos)
    check bytes.len == 4
    check desempacotarTernario(bytes, 20) == pesos

  test "sem dados devolve a base e extremo respeita o limite":
    let ia = novaMiniIaSigma("")
    check ia.esperaReconexaoMs(MedidasSigma()) == AjusteBase
    var m = MedidasSigma()
    m.falhasLogin = 1000.0
    let ajuste = ia.esperaReconexaoMs(m)
    check ajuste >= AjusteMinimo and ajuste <= AjusteMaximo

  test "aprendizado muda a saida":
    var ia = novaMiniIaSigma("")
    var m = MedidasSigma()
    m.falhasLogin = 5.0
    let antes = ia.esperaReconexaoMs(m)
    for _ in 1 .. 30:
      ia.registrarResultado(m, funcionou = false)
    let depois = ia.esperaReconexaoMs(m)
    echo "  ajuste antes=", antes, " depois de aprender=", depois,
         " pesos=", ia.pesos, " empacotados=", ia.pesosEmpacotados().len, " byte(s)"
    check depois != antes

suite "log persistente mini IA bot-sigma-nim":
  test "aprender grava log legivel e nova instancia retoma":
    let caminho = getTempDir() / "mini_ia_log_teste_bot-sigma-nim.log"
    removeFile(caminho)
    var m = MedidasSigma()
    m.latenciaLoginMs = 1000.0
    var ia = novaMiniIaSigma(caminho)
    for _ in 1 .. 30:
      ia.registrarResultado(m, funcionou = false)
    check fileExists(caminho)
    let conteudo = readFile(caminho)
    check "ts=" in conteudo
    check "entradas=" in conteudo
    check "ajuste=" in conteudo
    check "resultado=ruim" in conteudo
    check "pesos=" in conteudo
    var ia2 = novaMiniIaSigma(caminho)
    check ia2.pesos == ia.pesos
    check ia2.esperaReconexaoMs(m) == ia.esperaReconexaoMs(m)
    echo "  log: ", conteudo.splitLines()[^2]
    removeFile(caminho)

  test "log ausente ou corrompido nao quebra":
    let caminho = getTempDir() / "mini_ia_log_teste_bot-sigma-nim.log"
    removeFile(caminho)
    check novaMiniIaSigma(caminho).pesos == novaMiniIaSigma("").pesos
    writeFile(caminho, "lixo sem pesos\npesos=zz\npesos=\n")
    check novaMiniIaSigma(caminho).pesos == novaMiniIaSigma("").pesos
    removeFile(caminho)

suite "aprendizado no loop bot-sigma-nim":
  test "ciclos de login falhando gravam log, retomam e mudam a espera":
    let caminho = getTempDir() / "mini_ia_loop_teste_bot-sigma-nim.log"
    removeFile(caminho)
    var ia = novaMiniIaSigma(caminho)
    # Sem dados: espera padrao preservada.
    check ia.esperaReconexaoMs(MedidasSigma()) == 30000
    # Mesmo fluxo de bot.nim (fecharCiclo/medidasAtuais): espera com
    # medidas reais, depois registrarResultado(pendente, conectou).
    var falhas = 0.0
    var ok = 0.0
    var pendente = false
    var medidasPendentes = MedidasSigma()
    var esperaAntes = 0
    for i in 1 .. 30:
      let conectou = false  # login/ticket/socket falhando todo ciclo
      if pendente:
        ia.registrarResultado(medidasPendentes, conectou)
        pendente = false
      falhas = falhas * 0.8 + 1.0
      ok *= 0.8
      let m = medidasDeCicloSigma(falhas, 2500.0, ok, 2.0)
      if i == 2: esperaAntes = ia.esperaReconexaoMs(m)
      medidasPendentes = m
      pendente = true
    let esperaDepois = ia.esperaReconexaoMs(medidasPendentes)
    check fileExists(caminho)
    let conteudo = readFile(caminho)
    check conteudo.count("resultado=ruim") == 29  # 1o ciclo sem pendente
    echo "  loop: espera ciclo2=", esperaAntes, " apos 29 falhas=",
         esperaDepois, " falhasRecentes=", falhas, " pesos=", ia.pesos
    check esperaDepois != esperaAntes
    check esperaDepois >= AjusteMinimo and esperaDepois <= AjusteMaximo
    var ia2 = novaMiniIaSigma(caminho)
    check ia2.pesos == ia.pesos
    removeFile(caminho)

  test "ciclo bom grava e log impossivel nao derruba":
    let caminho = getTempDir() / "mini_ia_loop_teste_bot-sigma-nim.log"
    removeFile(caminho)
    var ia = novaMiniIaSigma(caminho)
    ia.registrarResultado(medidasDeCicloSigma(0.0, 300.0, 1.0, 1.0), true)
    check "resultado=bom" in readFile(caminho)
    removeFile(caminho)
    var iaSemLog = novaMiniIaSigma(
      getTempDir() / "pasta_que_nao_existe_xyz" / "mini_ia.log")
    iaSemLog.registrarResultado(medidasDeCicloSigma(5.0, 0.0, 0.0, 1.0),
                                false)
    check iaSemLog.esperaReconexaoMs(MedidasSigma()) == 30000
