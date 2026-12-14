#!/bin/bash
# Update the plugins listed in bundle/plugins.lock from their git upstream
#
# Usage: update_plugins.sh [dir...]
#   dir: a lock entry (plugins/tagbar) or a plugin name (tagbar); no argument = all entries
#
# Plain copy (base is a commit):
#   - upstream files: unchanged ones replaced, locally changed ones 3-way merged against base
#   - merge conflicts: markers left in the file, reported, base column not updated
#   - files deleted upstream: removed, unless changed locally
#   - files absent from both base and target: kept (local additions, doc/tags)
# Git checkout (base is "-"): fast-forward to the default branch, or checkout of the pinned commit
set -u
# Repo-local git variables cleared: GIT_DIR, GIT_WORK_TREE, GIT_INDEX_FILE...
# shellcheck disable=SC2046
unset $(git rev-parse --local-env-vars)

BUNDLE=$(cd "$(dirname "$0")/.." && pwd)
LOCK="$BUNDLE/plugins.lock"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

log() { echo "$*" >&2; }

# Args: lock entry dir; true when selected by the command line
selected() {
	[ ${#ARGS[@]} -eq 0 ] && return 0
	local A
	for A in "${ARGS[@]}"; do
		[ "$A" = "$1" ] || [ "plugins/$A" = "$1" ] && return 0
	done
	return 1
}

# Args: dir url track; prints the target commit
resolve() {
	if [ "$3" != "-" ]; then
		echo "$3"
	else
		git ls-remote "$2" HEAD | cut -f1
	fi
}

# Args: dir track
update_checkout() {
	local DST="$BUNDLE/$1"
	if [ -n "$(git -C "$DST" status --porcelain --untracked-files=no)" ]; then
		log "$1: local changes, skipped"
		return 1
	fi
	git -C "$DST" fetch -q --recurse-submodules=no origin || return 1
	local OLD
	OLD=$(git -C "$DST" rev-parse HEAD)
	if [ "$2" = "-" ]; then
		git -C "$DST" pull -q --ff-only || return 1
	else
		git -C "$DST" checkout -q "$2" || return 1
	fi
	git -C "$DST" -c fetch.recurseSubmodules=no submodule -q update --init --recursive || return 1
	local NEW
	NEW=$(git -C "$DST" rev-parse HEAD)
	if [ "$OLD" = "$NEW" ]; then
		return 0
	fi
	log "$1: ${OLD:0:8} -> ${NEW:0:8}"
	[ -e "$DST/install.py" ] && log "$1: rebuild needed: bundle/install/install_plugins.sh setup_youcompleteme"
	return 0
}

# Args: dir url base target; prints the conflict count
update_copy() {
	local DST="$BUNDLE/$1" URL=$2 BASE=$3 NEW=$4
	local CLONE="$TMP/clone" B="$TMP/base" N="$TMP/new"
	rm -rf "$CLONE" "$B" "$N"
	mkdir -p "$B" "$N"
	git clone -q --filter=blob:none --no-checkout "$URL" "$CLONE" || return 1
	git -C "$CLONE" fetch -q origin "$BASE" "$NEW" 2>/dev/null
	git -C "$CLONE" archive "$BASE" | tar -x -C "$B" || return 1
	git -C "$CLONE" archive "$NEW" | tar -x -C "$N" || return 1

	local F CHANGED=0 CONFLICTS=0
	# Upstream files of the target
	while IFS= read -r -d '' F; do
		F=${F#./}
		if [ ! -e "$DST/$F" ] || { [ -e "$B/$F" ] && cmp -s "$DST/$F" "$B/$F"; }; then
			cmp -s "$N/$F" "$DST/$F" 2>/dev/null && continue
			mkdir -p "$DST/$(dirname "$F")"
			cp "$N/$F" "$DST/$F"
			CHANGED=$((CHANGED + 1))
		elif cmp -s "$DST/$F" "$N/$F"; then
			continue
		elif [ -e "$B/$F" ]; then
			if git merge-file -L local -L base -L upstream "$DST/$F" "$B/$F" "$N/$F"; then
				log "$1: merged $F"
			else
				log "$1: CONFLICT $F"
				CONFLICTS=$((CONFLICTS + 1))
			fi
			CHANGED=$((CHANGED + 1))
		else
			log "$1: CONFLICT $F: local file, also added upstream, local kept"
			CONFLICTS=$((CONFLICTS + 1))
		fi
	done < <(cd "$N" && find . -type f -print0)

	# Base files deleted upstream
	while IFS= read -r -d '' F; do
		F=${F#./}
		[ -e "$N/$F" ] && continue
		[ -e "$DST/$F" ] || continue
		if cmp -s "$DST/$F" "$B/$F"; then
			rm -f "$DST/$F"
			CHANGED=$((CHANGED + 1))
		else
			log "$1: kept $F: deleted upstream, changed locally"
		fi
	done < <(cd "$B" && find . -type f -print0)
	find "$DST" -mindepth 1 -type d -empty -delete

	if [ -d "$DST/doc" ]; then
		vim -N -u NONE -i NONE -es -c "silent! helptags $DST/doc" -c 'qa!' </dev/null >/dev/null
	fi
	log "$1: ${BASE:0:8} -> ${NEW:0:8}, $CHANGED files, $CONFLICTS conflicts"
	echo "$CONFLICTS"
}

# Args: dir base
set_base() {
	awk -v d="$1" -v b="$2" '$1 == d && !/^#/ { $4 = b } { print }' "$LOCK" > "$TMP/lock"
	cat "$TMP/lock" > "$LOCK"
}

ARGS=("$@")
FAILED=0
mapfile -t LINES < "$LOCK"
for LINE in "${LINES[@]}"; do
	read -r DIR URL TRACK BASE <<< "$LINE"
	case "$DIR" in ""|"#"*) continue;; esac
	selected "$DIR" || continue
	if [ ! -d "$BUNDLE/$DIR" ]; then
		log "$DIR: missing directory, skipped"
		continue
	fi
	if [ "$BASE" = "-" ]; then
		update_checkout "$DIR" "$TRACK" || { log "$DIR: FAILED"; FAILED=$((FAILED + 1)); }
		continue
	fi
	NEW=$(resolve "$DIR" "$URL" "$TRACK")
	if [ -z "$NEW" ]; then
		log "$DIR: FAILED: upstream unreachable"
		FAILED=$((FAILED + 1))
		continue
	fi
	[ "$NEW" = "$BASE" ] && continue
	if ! CONFLICTS=$(update_copy "$DIR" "$URL" "$BASE" "$NEW"); then
		log "$DIR: FAILED"
		FAILED=$((FAILED + 1))
		continue
	fi
	if [ "$CONFLICTS" -eq 0 ]; then
		set_base "$DIR" "$NEW"
	else
		log "$DIR: fix the conflicts, then set its base to $NEW in $LOCK"
		FAILED=$((FAILED + 1))
	fi
done

if [ "$FAILED" -ne 0 ]; then
	log "update: $FAILED plugins need attention"
	exit 1
fi
log "update: done"
