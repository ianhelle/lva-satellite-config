#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_FILE="${1:-$REPO_DIR/config/satellite.env}"
[[ -f "$CONFIG_FILE" ]] || { echo "Missing $CONFIG_FILE"; exit 1; }
source "$CONFIG_FILE"
UID_NUM="$(id -u "$LINUX_USER")"

render() {
  sed \
    -e "s|__SATELLITE_NAME__|$SATELLITE_NAME|g" \
    -e "s|__LINUX_USER__|$LINUX_USER|g" \
    -e "s|__UID__|$UID_NUM|g" \
    -e "s|__LVA_DIR__|$LVA_DIR|g" \
    -e "s|__LVA_HOST__|$LVA_HOST|g" \
    -e "s|__LVA_PORT__|$LVA_PORT|g" \
    -e "s|__AUDIO_INPUT_DEVICE__|$AUDIO_INPUT_DEVICE|g" \
    -e "s|__AUDIO_INPUT_CHANNELS__|$AUDIO_INPUT_CHANNELS|g" \
    -e "s|__AUDIO_OUTPUT_DEVICE__|$AUDIO_OUTPUT_DEVICE|g" \
    -e "s|__MIC_AUTO_GAIN__|$MIC_AUTO_GAIN|g" \
    -e "s|__MIC_NOISE_SUPPRESSION__|$MIC_NOISE_SUPPRESSION|g" \
    -e "s|__WAKE_WORD_DIR__|$WAKE_WORD_DIR|g" \
    -e "s|__WAKE_MODEL__|$WAKE_MODEL|g" \
    -e "s|__STOP_MODEL__|$STOP_MODEL|g" \
    -e "s|__CONTINUE_CONVERSATION_DELAY__|$CONTINUE_CONVERSATION_DELAY|g" \
    -e "s|__PERIPHERAL_HOST__|$PERIPHERAL_HOST|g" \
    -e "s|__PERIPHERAL_PORT__|$PERIPHERAL_PORT|g" \
    -e "s|__LED_BRIGHTNESS__|$LED_BRIGHTNESS|g" "$1"
}

mkdir -p "$WAKE_WORD_DIR"
if [[ -d "$REPO_DIR/wakewords" ]]; then cp -v "$REPO_DIR"/wakewords/* "$WAKE_WORD_DIR"/ 2>/dev/null || true; fi
render "$REPO_DIR/systemd/linux-voice-assistant.service.template" | sudo tee /etc/systemd/system/linux-voice-assistant.service >/dev/null

if [[ "${ENABLE_RESPEAKER_LEDS:-no}" == "yes" ]]; then
  LED_DIR="/home/$LINUX_USER/lva-leds"; mkdir -p "$LED_DIR"; cp "$REPO_DIR/leds/2mic_lva_leds.py" "$LED_DIR/"
  [[ -d "$LED_DIR/.venv" ]] || python3 -m venv "$LED_DIR/.venv"
  "$LED_DIR/.venv/bin/pip" install -q gpiozero spidev websockets
  render "$REPO_DIR/systemd/2mic-leds.service.template" | sudo tee /etc/systemd/system/2mic_leds.service >/dev/null
fi

sudo systemctl disable --now wyoming-satellite.service 2>/dev/null || true
sudo systemctl disable --now wyoming-openwakeword.service 2>/dev/null || true
sudo systemctl daemon-reload
sudo systemctl enable --now linux-voice-assistant.service
if [[ "${ENABLE_RESPEAKER_LEDS:-no}" == "yes" ]]; then sudo systemctl enable --now 2mic_leds.service; fi

echo "Deployment complete"
