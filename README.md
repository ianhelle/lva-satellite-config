# Linux Voice Assistant Satellite Configuration

Personal deployment repo for Raspberry Pi satellites running OHF Linux Voice Assistant.

This repo does not vendor Linux Voice Assistant itself. The install script clones the upstream project into `/home/<user>/linux-voice-assistant`.

## Layout

```text
config/
  satellite.env.example
leds/
  2mic_lva_leds.py
scripts/
  01-install-base.sh
  02-install-lva.sh
  03-deploy-satellite.sh
  04-test-audio.sh
systemd/
  linux-voice-assistant.service.template
  2mic-leds.service.template
```

## Workflow

```bash
git clone <YOUR-PRIVATE-REPO-URL> ~/lva-satellite-config
cd ~/lva-satellite-config
cp config/satellite.env.example config/satellite.env
nano config/satellite.env
./scripts/01-install-base.sh
# reboot recommended
./scripts/02-install-lva.sh
./scripts/04-test-audio.sh
./scripts/03-deploy-satellite.sh
```

`config/satellite.env` is gitignored because it is machine-specific.

If you want to keep custom wake-word files in the repo, create `wakewords/` containing `glados.tflite` and `glados.json`. If redistribution/licensing is uncertain, keep that directory out of Git and copy the files separately.
