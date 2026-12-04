#!/usr/bin/env bash
set -uo pipefail

BOT_BIN="/home/ubuntu/sigma-bot/bot-sigma-rust"
WORKDIR="/home/ubuntu/sigma-bot"
cd "$WORKDIR" || exit 1

echo "===================================================================="
echo "🛡️  SIGMA AUTONOMOUS ANTI-BAN SUPERVISOR (ORGANIC PACING & NAPPING)"
echo "===================================================================="

while true; do
    # 1. Determina a duração da sessão ativa (entre 120 e 200 minutos: ~2h a 3h20m)
    SESSION_MINS=$((120 + RANDOM % 80))
    SESSION_SECS=$((SESSION_MINS * 60))
    SESSION_HOURS=$(awk "BEGIN {printf \"%.1f\", $SESSION_MINS/60}")
    
    echo "🟢 [$(date '+%Y-%m-%d %H:%M:%S')] Iniciando sessão ativa de caça: ${SESSION_MINS}m (~${SESSION_HOURS}h)"
    
    # Executa o bot com timeout de sessão orgânica
    timeout --preserve-status --signal=SIGTERM "${SESSION_SECS}s" "$BOT_BIN"
    EXIT_CODE=$?
    
    echo "🟡 [$(date '+%Y-%m-%d %H:%M:%S')] Sessão finalizada (Código de saída: $EXIT_CODE)."
    
    # 2. Determina o tempo de descanso/soneca (napping)
    CURRENT_HOUR=$(date +%H)
    if [ "$CURRENT_HOUR" -ge 1 ] && [ "$CURRENT_HOUR" -le 5 ]; then
        # Durante a madrugada (01h às 05h), simula sono prolongado (60 a 120 minutos)
        SLEEP_MINS=$((60 + RANDOM % 60))
        echo "🌙 [$(date '+%Y-%m-%d %H:%M:%S')] Madrugada detectada. Pausa estendida de sono humano..."
    else
        # Durante o dia, pausa orgânica para refeição/distração (25 a 45 minutos)
        SLEEP_MINS=$((25 + RANDOM % 20))
    fi
    
    SLEEP_SECS=$((SLEEP_MINS * 60))
    echo "💤 [$(date '+%Y-%m-%d %H:%M:%S')] Entrando em modo Soneca (napping offline) por ${SLEEP_MINS} minutos..."
    echo "   (O servidor registra a conta como offline, zerando o contador 24/7 e acumulando recompensas)"
    
    sleep "$SLEEP_SECS"
    
    echo "⏰ [$(date '+%Y-%m-%d %H:%M:%S')] Fim do período de descanso. Renovando tokens e iniciando novo ciclo..."
done
