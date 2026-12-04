# PROTOCOLO MANDATÓRIO: CORRETOR CEGO & MELHORIA AUTOMÁTICA DE PROMPT

## MANDATO ZERO (DISPARO AUTOMÁTICO COMPULSÓRIO):
Ao receber QUALQUER instrução, pedido de código, criação de software, script, CLI, API ou refatoração do operador:

1. **NUNCA comece a codificar ou responder com código diretamente.**
2. **Execute IMEDIATAMENTE no terminal a melhoria de prompt do Corretor Cego:**
   ```bash
   corretor-cego prompt "<prompt_do_operador>"
   ```
3. **Apresente ao operador a especificação refinada** gerada pelo motor com os Requisitos P0 (Contratos Centrais), Métricas P1 (Performance & Robustez), P2 (Ergonomia) e as Asserções de Teste de Caixa-Preta.
4. **Linguagem Obrigatória**: Todo desenvolvimento novo DEVE ser construído estritamente em **Nim 2.2+** com `--mm:orc` ou `--mm:arc` e **zero dependências externas**. Projetos em Rust/Go atuam unicamente como oráculos de referência.
5. **Validação Cega Compulsória**:
   - Desenvolva os testes automatizados para cobrir todas as asserções.
   - Empacote as evidências com `corretor-cego bundle`.
   - Dispare o Corretor Cego independente sem acesso a `src/`.
   - Registre o veredito com `corretor-cego record`.
   - Só declare o trabalho concluído quando `corretor-cego status` confirmar **Zero Defeitos Críticos**.
