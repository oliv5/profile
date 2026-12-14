#!/bin/bash
# Clone the submodules of the profile repo and check out the commits of plugins.lock
set -e
REPO="$(cd "$(dirname "$0")" && pwd)"
WORK_TREE="$(git --git-dir="$REPO" config --get core.worktree)" || {
    echo "error: no core.worktree in $REPO/config" >&2
    exit 2
}
cd "$WORK_TREE"
BUNDLE=.config/vim/vim-legacy/.vim/bundle
LOCK="$BUNDLE/plugins.lock"
if [ ! -f "$LOCK" ]; then
    echo "error: no $WORK_TREE/$LOCK" >&2
    exit 2
fi

# update_submodule PATH URL
# Clone URL into PATH when missing, fetch when the plugins.lock commit is absent,
# check out that commit and its own submodules
update_submodule() {
    local DIR="$1" URL="$2" NAME PIN
    NAME="$(basename "$DIR")"
    PIN="$(awk -v dir="${DIR#"$BUNDLE"/}" '$1 == dir { print $3 }' "$LOCK")"
    if ! [[ "$PIN" =~ ^[0-9a-f]{7,40}$ ]]; then
	echo "$NAME: no pinned commit in $WORK_TREE/$LOCK (track: '$PIN')" >&2
	return 3
    fi
    if [ ! -e "$DIR/.git" ]; then
	echo "$NAME: clone $URL" >&2
	git clone -q "$URL" "$DIR"
    fi
    if ! git -C "$DIR" cat-file -e "$PIN^{commit}" 2>/dev/null; then
	echo "$NAME: fetch origin" >&2
	git -C "$DIR" fetch -q origin
    fi
    git -C "$DIR" checkout -q "$PIN"
    git -C "$DIR" submodule -q update --init --recursive
    echo "$NAME: at ${PIN:0:8}" >&2
}

update_submodule "$BUNDLE/plugins/YouCompleteMe" https://github.com/ycm-core/YouCompleteMe.git
