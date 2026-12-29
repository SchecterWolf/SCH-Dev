#!/bin/bash
set -eo pipefail

codex_dir=${CODEX_INSTALL_DIR:-$HOME/.local/bin}
if [[ -x "$codex_dir/codex" ]]; then
    echo "Codex is already installed."
elif codex_path=$(type -P codex); then
    echo "Codex is already installed."
    codex_dir=$(dirname -- "$codex_path")
else
    if ! command -v curl >/dev/null; then
        sudo apt-get install -y curl ca-certificates
    fi

    curl -fsSL https://chatgpt.com/codex/install.sh | sh
fi

printf -v path_line '[[ ":$PATH:" == *:%q:* ]] || export PATH=%q:"$PATH"' "$codex_dir" "$codex_dir"
if [[ ! -f "$HOME/.bashrc" ]] || ! grep -Fxq -- "$path_line" "$HOME/.bashrc"; then
    printf '\n%s\n' "$path_line" >> "$HOME/.bashrc"
    echo "Updated ~/.bashrc. Run 'source ~/.bashrc' to update this shell."
fi
