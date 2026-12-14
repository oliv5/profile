#!/bin/bash
# Install the missing vim-legacy plugins and check out the YouCompleteMe commit of plugins.lock
set -e
REPO="$(cd "$(dirname "$0")" && pwd)"
WORK_TREE="$(git --git-dir="$REPO" config --get core.worktree)" || {
    echo "error: no core.worktree in $REPO/config" >&2
    exit 2
}
INSTALL="$WORK_TREE/.config/vim/vim-legacy/.vim/bundle/install"
if [ ! -d "$INSTALL" ]; then
    echo "error: no $INSTALL" >&2
    exit 2
fi

sh "$INSTALL/install_plugins.sh" download
bash "$INSTALL/update_plugins.sh" YouCompleteMe
