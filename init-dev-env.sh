#!/bin/bash

print_usage() {
    cat << EOF >&2
Description:
This script sets up Schecter's preferred dev environment on Ubuntu 24.04 LTS or newer LTS releases.

Usage: $(basename "$0") [options]

options:
    -c      Install config files only
    -d      Install deps only
    -t      Install Tools only
    -h      Show help

EOF
exit 1
}

INST_CONF="Conf"
INST_DEPS="Deps"
INST_TOOLS="Tools"
# NOTE: Order matters
ARY_INSTALL_DIRS=(
    $INST_DEPS
    $INST_CONF
    $INST_TOOLS
)

while (( "$#" )); do
	case "$1" in
        -c)
            ARY_INSTALL_DIRS=($INST_CONF)
            shift
            ;;
        -d)
            ARY_INSTALL_DIRS=($INST_DEPS)
            shift
            ;;
        -t)
            ARY_INSTALL_DIRS=($INST_TOOLS)
            shift
            ;;
		--help|-*|--*=) # unsupported flags
			print_usage
			;;
		*) # ignore unused positional arguments
            shift
            ;;
	esac
done

if [[ ! -r /etc/os-release ]]; then
    echo "Error: Cannot verify Ubuntu version without /etc/os-release." >&2
    exit 1
fi

. /etc/os-release || exit 1
if [[ "$ID" != ubuntu || "$VERSION" != *LTS* || ! "$VERSION_ID" =~ ^[0-9]+\.[0-9]+$ ]] ||
    ! dpkg --compare-versions "$VERSION_ID" ge 24.04; then
    echo "Error: Ubuntu 24.04 LTS or a newer LTS release is required. Detected: ${PRETTY_NAME:-unknown OS}." >&2
    exit 1
fi

# Call install foreach install dir
for _install in ${ARY_INSTALL_DIRS[@]}; do
    $_install/install.sh
done
