#!/bin/sh
LIST_REPO_RECURSIVE=""
# Entry: URL, or URL@dir when the plugin dir name is not the URL basename
LIST_REPO_SIMPLE="
    https://github.com/vim-scripts/CCVext.vim
    https://github.com/vim-scripts/cctree
    https://github.com/vim-scripts/command-t
    https://github.com/preservim/tagbar
    https://github.com/vim-scripts/buftabs
    https://github.com/vim-scripts/BufLine
    https://github.com/vim-scripts/highlight.vim
    https://github.com/vim-scripts/MultipleSearch.git
    https://github.com/vim-scripts/YankRing.vim
    https://github.com/Raimondi/yaifa@yaifa.vim
    https://github.com/yegappan/taglist@taglist.vim
    https://github.com/vim-scripts/project.vim
    https://github.com/vim-scripts/OmniCppComplete
    https://github.com/vim-scripts/SyntaxComplete
    https://github.com/xavierd/clang_complete
    https://github.com/wenlongche/SrcExpl
    https://github.com/fholgado/minibufexpl.vim
    https://github.com/will133/vim-dirdiff
    https://github.com/xolox/vim-easytags
    https://github.com/tpope/vim-commentary
    https://github.com/WolfgangMehner/vim-plugins@vim-ide
    https://github.com/sukima/xmledit
    https://github.com/preservim/nerdtree
    https://github.com/ctrlpvim/ctrlp.vim
    https://github.com/mtth/scratch.vim
    https://github.com/powerman/vim-plugin-AnsiEsc.git
    https://github.com/cofyc/vim-uncrustify.git
    https://github.com/craigemery/vim-autotag.git
    https://github.com/ludovicchabant/vim-gutentags.git
    https://github.com/skywind3000/gutentags_plus.git
    https://github.com/SirVer/ultisnips.git
    https://github.com/honza/vim-snippets.git
    https://github.com/pechorin/any-jump.vim
    https://github.com/mg979/vim-visual-multi
"

plugin_dst() {
    local NAME="${1##*@}"
    [ "$NAME" = "$1" ] && NAME="$(basename "$1" .git)"
    echo "$HOME/.vim/bundle/plugins/$NAME"
}

download() {
    local URL
    local DST
    for URL in $LIST_REPO_SIMPLE; do
	DST="$(plugin_dst "$URL")"
	URL="${URL%@*}"
	if [ -d "$DST" ]; then
	    git clone --depth 1 --no-checkout "$URL" "$DST/.tmp" &&
		mv "$DST/.tmp/.git" "$DST/.git" &&
		rmdir "$DST/.tmp" &&
		git -C "$DST" checkout -f
	else
	    git clone --depth 1 "$URL" "$DST"
	fi
    done
    for URL in $LIST_REPO_RECURSIVE; do
	DST="$(plugin_dst "$URL")"
	URL="${URL%@*}"
	if [ -d "$DST" ]; then
	    git clone --recurse-submodules --shallow-submodules --depth 1 --no-checkout "$URL" "$DST/.tmp" &&
		mv "$DST/.tmp/.git" "$DST/.git" &&
		rmdir "$DST/.tmp" &&
		git -C "$DST" checkout -f
	else
	    git clone --recurse-submodules --shallow-submodules --depth 1 "$URL" "$DST"
	fi
    done
}

remove_git_subfolder() {
    find "$HOME/.vim/bundle/plugins/" -name .git -print0 | xargs -r0 rm -r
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

setup_coc() {
    setup_nodejs
    git clone --depth 1 -b release https://github.com/neoclide/coc.nvim ~/.vim/bundle/plugins/coc.nvim
    cd ~/.vim/bundle/plugins/coc.nvim
    if [ "$1" = "global_conf" ]; then
	ln -sf ~/.vim/bundle/config/coc-settings.json ~/.vim/ # for gvim
	ln -sf ~/.vim/bundle/config/coc-settings.json ~/.config/nvim/ # for neovim
    fi
}

# Last YouCompleteMe commit supporting Vim 8.2.3995 (2024-08-27)
YCM_PIN=b6e8c64d96b02d60b3751d6a51af7dc958054f8f

setup_youcompleteme() {
    setup_nodejs
    setup_clangd
    local DST="$HOME/.vim/bundle/plugins/YouCompleteMe"
    if [ ! -d "$DST/.git" ]; then
	git clone https://github.com/ycm-core/YouCompleteMe.git "$DST"
    fi
    cd "$DST"
    git fetch origin
    git checkout "$YCM_PIN"
    git submodule update --init --recursive
    # Add cmake_args.append( '-DUSE_SYSTEM_ABSEIL=1' ) in GetCmakeArgs() in third_party/ycmd/build.py
    #./install.py --all
    # Build with the system python3 embedded in Vim
    /usr/bin/python3 ./install.py --clang-completer --clangd-completer
}

# Main
case "$1" in
    download|update)
	download
	remove_git_subfolder
    ;;
    setup_youcompleteme)
	shift
	(set -e; setup_youcompleteme "$@")
    ;;
    setup_coc)
	shift
	#(set -e; setup_coc "$@") # Already in profile.git
	(set -e; setup_coc_clangd "$@")
    ;;
esac
