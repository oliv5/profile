#!/bin/sh
# Repo-local git variables cleared: GIT_DIR, GIT_WORK_TREE, GIT_INDEX_FILE...
# shellcheck disable=SC2046
unset $(git rev-parse --local-env-vars)
BUNDLE="$(cd "$(dirname "$0")/.." && pwd)"
LOCK="$BUNDLE/plugins.lock"

# Install the plugins of plugins.lock whose directory is missing
# Plain copy: files of the base commit, no .git
# Git checkout (base "-"): clone, checkout of the track commit, submodules
download() {
    local DIR URL TRACK BASE DST TMP
    grep -v '^#' "$LOCK" | while read -r DIR URL TRACK BASE; do
	[ -n "$DIR" ] || continue
	DST="$BUNDLE/$DIR"
	[ -e "$DST" ] && continue
	echo "$DIR: install" >&2
	if [ "$BASE" = "-" ]; then
	    git clone -q --no-recurse-submodules "$URL" "$DST" || continue
	    if [ "$TRACK" != "-" ]; then
		git -C "$DST" checkout -q "$TRACK" || continue
	    fi
	    git -C "$DST" -c fetch.recurseSubmodules=no submodule -q update --init --recursive
	else
	    TMP="$(mktemp -d)"
	    if git clone -q --filter=blob:none --no-checkout "$URL" "$TMP" && mkdir -p "$DST"; then
		git -C "$TMP" archive "$BASE" | tar -x -C "$DST"
	    fi
	    rm -rf "$TMP"
	fi
	if [ -d "$DST/doc" ]; then
	    vim -N -u NONE -i NONE -es -c "silent! helptags $DST/doc" -c 'qa!' </dev/null >/dev/null
	fi
    done
}

setup_clangd() {
    if ! command -v clangd >/dev/null 2>&1; then
	sudo apt install clangd-15
	sudo update-alternatives --install /usr/bin/clangd clangd /usr/bin/clangd-15 100
    fi
}

setup_nodejs() {
    if ! command -v node >/dev/null 2>&1; then
	# Install nodejs > 14.x
	sudo curl -fsSL -o /usr/local/bin/n https://raw.githubusercontent.com/tj/n/master/bin/n
	sudo chmod +x /usr/local/bin/n
	sudo n stable
    fi
}

setup_yarn() {
    if ! command -v yarn >/dev/null 2>&1; then
	sudo apt-get update && sudo apt-get install yarn
    fi
}
    
setup_esbuild() {
    # Local install
    npm install --save-exact esbuild
}

setup_coc_clangd() {
    local DST="$HOME/.config/coc/extensions/node_modules/coc-clangd"
    setup_clangd
    if [ "$1" = "prebuild" ]; then
	vim -c 'CocInstall -sync coc-json coc-html coc-clangd|q'
	vim -c 'CocUpdateSync|q'
    elif [ "$1" = "manual" ]; then
	git clone --depth 1 https://github.com/clangd/coc-clangd "$DST"
	cd "$DST"
	setup_yarn &&
	    setup_esbuild &&
	    yarn install &&
	    npm run build
    fi
}

setup_youcompleteme() {
    setup_nodejs
    setup_clangd
    local DST="$BUNDLE/plugins/YouCompleteMe"
    local PIN
    PIN="$(awk '$1 == "plugins/YouCompleteMe" { print $3 }' "$LOCK")"
    [ -n "$PIN" ] || { echo "YouCompleteMe: no entry in $LOCK" >&2; return 1; }
    if [ ! -d "$DST/.git" ]; then
	git clone --no-recurse-submodules https://github.com/ycm-core/YouCompleteMe.git "$DST"
    fi
    cd "$DST"
    git fetch --recurse-submodules=no origin
    git checkout "$PIN"
    git -c fetch.recurseSubmodules=no submodule update --init --recursive
    # Add cmake_args.append( '-DUSE_SYSTEM_ABSEIL=1' ) in GetCmakeArgs() in third_party/ycmd/build.py
    #./install.py --all
    # Build with the system python3 embedded in Vim
    /usr/bin/python3 ./install.py --clang-completer --clangd-completer
}

# Main
case "$1" in
    download)
	download
    ;;
    update)
	shift
	exec bash "$BUNDLE/install/update_plugins.sh" "$@"
    ;;
    setup_youcompleteme)
	shift
	(set -e; setup_youcompleteme "$@")
    ;;
    setup_coc)
	shift
	(set -e; setup_coc_clangd "$@")
    ;;
esac
