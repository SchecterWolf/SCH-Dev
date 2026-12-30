#!/bin/bash
########################################################################################
## Script Name	: install.sh
## Author      	: Schecter Wolf
## Email       	: schecterwolfe@gmail.com
## License 		: Copyright (C) 2023  Schecter Wolf
##
## 				  This program is free software: you can redistribute it and/or modify
## 				  it under the terms of the GNU General Public License as published by
## 				  the Free Software Foundation, either version 3 of the License, or
## 				  (at your option) any later version.
##
## 				  This program is distributed in the hope that it will be useful,
## 				  but WITHOUT ANY WARRANTY; without even the implied warranty of
## 				  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
## 				  GNU General Public License for more details.
##
## 				  You should have received a copy of the GNU General Public License
## 				  along with this program.  If not, see <http://www.gnu.org/licenses/>.
## Description	: Installs vim, vim plugins, and plugin support files
########################################################################################

print_usage() {
    cat << EOF >&2
Description:
This script sets up vim config files

Usage: $(basename "$0") [options]

options:
    -h      Show help

EOF
exit 1
}

VIM_CONF_DIR=$(dirname $0)
VIM_HOME="$HOME/.vim"

COLOR_GREEN='\033[0;32m'
COLOR_NONE='\033[0m'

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

if ! command -v vim >/dev/null; then
    echo "Full Vim is missing. Install the vim package before configuring plugins." >&2
    exit 1
fi

# Ubuntu can install Node.js without npm, which CocInstall requires.
if ! command -v npm >/dev/null; then
    echo "Installing npm for CoC extensions..."
    sudo apt-get install -y npm || exit 1
fi
if ! node --version || ! npm --version; then
    echo "CoC requires working node and npm commands." >&2
    exit 1
fi

# Install conf files to default system location
echo "Installing VIM source config"
cp -p $VIM_CONF_DIR/vimrc $HOME/.vimrc

# Install vim-plug
if [[ ! -s "$VIM_HOME/autoload/plug.vim" ]]; then
    echo -e "Installing vim-plug plugin manager..."
    curl -fLo "$VIM_HOME/autoload/plug.vim" --create-dirs https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim || exit 1
fi

# vim-plug to install plugins
echo -e "Installing VIM ${COLOR_GREEN}plugins${COLOR_NONE}..."
vim +'PlugInstall --sync' +qall || exit 1

# coc install extensions
echo -e "Installing VIM ${COLOR_GREEN}coc extensions${COLOR_NONE}..."
ARY_COC_EXT=(
    "coc-clangd"
    "coc-docker"
    "coc-html"
    "coc-java"
    "coc-json"
    "coc-markdownlint"
    "coc-pyright"
    "coc-sh"
    "coc-snippets"
    "coc-spell-checker"
)
vim -c "CocInstall -sync ${ARY_COC_EXT[*]}" -c 'qall!' &> /dev/null || exit 1

# CoC can report individual failures without returning a Vim error.
coc_home="${XDG_CONFIG_HOME:-$HOME/.config}/coc"
for _ext in "${ARY_COC_EXT[@]}"; do
    if [[ ! -s "$coc_home/extensions/node_modules/$_ext/package.json" ]]; then
        echo "CoC extension missing: $_ext. Run :CocInstall $_ext in Vim for details." >&2
        exit 1
    fi
done
# Install settings first so we don't overwrite the path saved by coc-clangd.
cp "$VIM_CONF_DIR/coc-settings.json" "$VIM_HOME" || exit 1

# An unnamed C++ buffer activates coc-clangd. Wait for command registration
# after VimEnter, then use a synchronous request instead of :CocCommand.
echo -e "Installing ${COLOR_GREEN}clangd${COLOR_NONE}..."
if ! timeout --foreground --kill-after=5s 5m vim -n -i NONE -c 'setfiletype cpp' -c '
function! InstallClangd(timer)
    if !get(g:, "coc_service_initialized", 0)
        return
    endif
    try
        if index(map(CocAction("commands"), "v:val.id"), "clangd.install") < 0
            return
        endif
        call timer_stop(a:timer)
        call CocAction("runCommand", "clangd.install")
        qall!
    catch
        echom v:exception
        cquit
    endtry
endfunction
call timer_start(100, "InstallClangd", {"repeat": -1})'; then
    echo "CoC clangd installation failed or timed out." >&2
    exit 1
fi

# coc-clangd reports download errors in Vim without throwing an exception.
clangd_bin=$(node -p 'require(process.argv[1])["clangd.path"] || ""' "$VIM_HOME/coc-settings.json") || exit 1
clangd_bin=${clangd_bin/#\~\//$HOME/}
if [[ -z "$clangd_bin" ]] || ! "$clangd_bin" --version; then
    echo "Could not verify the clangd installation." >&2
    exit 1
fi
echo "Finished!"

# Install my custom ultisnips
cp -r "$VIM_CONF_DIR/ultisnips" "$coc_home"

