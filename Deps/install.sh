#!/bin/bash

print_usage() {
    cat << EOF >&2
Description:
This script sets up dev config files

Usage: $(basename "$0") [options]

options:
    -h      Show help

EOF
exit 1
}

SUDO='/usr/bin/sudo'

POSITIONAL_PARAMS=""
while (( "$#" )); do
	case "$1" in
		--help|-*|--*=) # unsupported flags
			print_usage
			;;
		*) # preserve positional arguments
            POSITIONAL_PARAMS="$POSITIONAL_PARAMS $1"
            shift
            ;;
	esac
done
eval set -- "$POSITIONAL_PARAMS"

# Install dev env bins
ARY_APT_BINS=(
    "ansible"
    "build-essential"
    "cppcheck"
    "git"
    "git-gui"
    "gitk"
    "gdb"
    "htop"
    "nmap"
    "screen"
    "terminator"
    "valgrind"
    "vim"
    "wireshark"
    "openjdk-17-jdk-headless"
)
ARY_SNAP_BINS=(
    "drawio"
    "postman"
)

. /etc/os-release
if [[ "$ID" == ubuntu && "$VERSION_ID" == 26.04 ]]; then
    # An unavailable package aborts the entire APT transaction, including Vim.
    ARY_APT_BINS+=(docker.io docker-cli curl)

    # Use Ubuntu's Vim. Disable the unsupported PPA left by earlier runs.
    vim_ppa=/etc/apt/sources.list.d/jonathonf-ubuntu-vim-resolute.sources
    if [[ -f "$vim_ppa" ]]; then
        "$SUDO" mv -n "$vim_ppa" "$vim_ppa.disabled" || exit 1
    fi
else
    ARY_APT_BINS+=(docker)
    sudo add-apt-repository ppa:jonathonf/vim
fi
sudo apt-add-repository ppa:git-core/ppa

# apt installs
$SUDO apt update
$SUDO apt install "${ARY_APT_BINS[@]}"
$SUDO apt autoclean
$SUDO apt autoremove

# snap installs
$SUDO snap install "${ARY_SNAP_BINS[@]}"

# Python deps
pip install virtualenv

# Install nodejs
if [ "$(command -v node)" == "" ]; then
    echo "Attempting to install the most recent nodejs..."

    sudo apt-get install -y ca-certificates curl gnupg
    sudo mkdir -p /etc/apt/keyrings
    curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | sudo gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg

    NODE_MAJOR=20
    echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_${NODE_MAJOR}.x nodistro main" | sudo tee /etc/apt/sources.list.d/nodesource.list

    sudo apt-get update
    sudo apt-get install nodejs -y
fi

