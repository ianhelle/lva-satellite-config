#!/usr/bin/env bash
set -euo pipefail

echo "=== PipeWire status ==="
wpctl status || true

echo
echo "=== Sources ==="
pactl list short sources || true

echo
echo "=== Sinks ==="
pactl list short sinks || true

echo
echo "=== LVA device listing ==="
LVA_DIR="${LVA_DIR:-$HOME/linux-voice-assistant}"
if [[ -x "$LVA_DIR/docker-entrypoint.sh" ]]; then
  cd "$LVA_DIR"
  timeout 8s env LIST_DEVICES=1 PREFERENCES_FILE=/tmp/lva-device-test-preferences.json ./docker-entrypoint.sh || true
else
  echo "LVA not installed at $LVA_DIR"
fi
