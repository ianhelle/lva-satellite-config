#!/usr/bin/env bash
set -euo pipefail
USER_NAME="${SUDO_USER:-$USER}"

echo "Installing PipeWire and LVA prerequisites for $USER_NAME..."
sudo apt update
sudo apt install -y \
  avahi-utils pulseaudio-utils alsa-utils \
  pipewire pipewire-bin pipewire-alsa pipewire-pulse wireplumber \
  pipewire-audio-client-libraries pipewire-audio libspa-0.2-bluetooth \
  build-essential libmpv-dev libasound2-plugins ca-certificates \
  iproute2 procps git jq curl wget python3-venv python3-dev python3-pip dfu-util

sudo loginctl enable-linger "$USER_NAME"
sudo usermod -aG audio "$USER_NAME"

if [[ -f /etc/asound.conf && ! -f /etc/asound.conf.pre-lva ]]; then
  sudo mv /etc/asound.conf /etc/asound.conf.pre-lva
  echo "Moved /etc/asound.conf -> /etc/asound.conf.pre-lva"
fi

sudo mkdir -p /etc/pipewire/pipewire.conf.d
sudo tee /etc/pipewire/pipewire.conf.d/linux-voice-assistant.conf >/dev/null <<'PWEOF'
context.properties = {
    default.clock.rate = 16000
}
PWEOF

echo "Base install complete. Reboot before continuing."
