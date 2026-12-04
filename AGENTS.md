# AGENTS.md — Protocolo Global: Corretor Cego & Nim 2.2+ Primário

Universal agent configuration following the open `agents.md` specification.

## MANDATO ZERO: MELHORIA AUTOMÁTICA DE PROMPT COMPULSÓRIA
Ao receber QUALQUER pedido ou instrução em linguagem natural para desenvolvimento, automação, script ou refatoração:

1. **DISPARO AUTOMÁTICO**: NUNCA inicie a implementação sem antes refinar o prompt com a CLI nativa:
   ```bash
   corretor-cego prompt "<prompt_do_usuario>"
   ```
2. **CONTRATO DE ENGENHARIA**: Adote os requisitos ranqueados gerados pelo motor:
   - **P0**: Contratos inegociáveis, invariantes de segurança e determinismo.
   - **P1**: Limites de memória, latência P99, timeouts e resiliência a estresse.
   - **P2**: Otimizações de binário e ergonomia.
3. **LINGUAGEM PRIMÁRIA**: **Nim 2.2+** obrigatório (`--mm:orc`, zero dependências externas, compilador nativo). Go e Rust atuam exclusivamente como oráculos de referência.
4. **CICLO DE VALIDAÇÃO CEGA**:
   - `corretor-cego next`: Inicia a rodada de melhoria.
   - `corretor-cego bundle`: Gera o pacote isolado sem `src/`.
   - `corretor-cego record`: Registra o veredito do auditor independente.
   - `corretor-cego status`: Verifica se a condição de parada foi atingida.
5. **CRITÉRIO DE CONCLUSÃO**: NUNCA considere a tarefa pronta sem atingir **0 Defeitos Críticos** comprovados em testes de caixa-preta.
