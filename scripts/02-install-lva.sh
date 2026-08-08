#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_FILE="${1:-$REPO_DIR/config/satellite.env}"
[[ -f "$CONFIG_FILE" ]] || { echo "Missing $CONFIG_FILE"; exit 1; }
source "$CONFIG_FILE"

if [[ ! -d "$LVA_DIR/.git" ]]; then
  git clone "$LVA_REPO" "$LVA_DIR"
fi
cd "$LVA_DIR"
chmod +x docker-entrypoint.sh script/setup
if [[ "${LOW_RESOURCE_BUILD:-no}" == "yes" ]]; then
  script/setup --cxxflags="-O1 -g0" --makeflags="-j1"
else
  script/setup
fi
