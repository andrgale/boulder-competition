#!/bin/bash
# Verifica dell'allineamento: pub get, gen-l10n, analyze e build web (gestionale
# e app atleti). L'output finisce in .claude_xfer/verifica.log, che Claude legge.
cd "$(dirname "$0")"
LOG=.claude_xfer/verifica.log
mkdir -p .claude_xfer
F="fvm flutter"; command -v fvm >/dev/null || F="flutter"
{
  echo "=== $(date)"; $F --version
  echo "=== pub get";            $F pub get
  echo "=== gen-l10n";           $F gen-l10n
  echo "=== analyze";            $F analyze --no-fatal-infos --no-fatal-warnings
  echo "=== build web (main)";   $F build web -t lib/main.dart --release
  echo "=== build web (smartphone)"; $F build web -t lib/main_smartphone.dart --release -o build/web_athlete
  echo "=== FINE"
} > "$LOG" 2>&1
echo "Fatto: log in $LOG"
