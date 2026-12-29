#!/bin/bash
set -eo pipefail

if command -v codex >/dev/null || [[ -x "${CODEX_INSTALL_DIR:-$HOME/.local/bin}/codex" ]]; then
    echo "Codex is already installed."
    exit 0
fi

if ! command -v curl >/dev/null; then
    sudo apt-get install -y curl ca-certificates
fi

curl -fsSL https://chatgpt.com/codex/install.sh | sh
