#!/bin/sh

# Find file in a CVS, fallback to std file search otherwise
alias dff='_dfind'
_dfind() { local DIR="$(dirname "$1")"; if git_exists "$DIR"; then git ls-files "*$@"; elif svn_exists "$DIR"; then svn ls -R "$DIR" | grep -E "$@"; else _ffind "$@"; fi; }

# Find a CVS root folder
alias rff='_rfind'
_rfind() { if svn_exists "$@"; then svn_root "$@"; elif git_exists "$@"; then git_worktree "$@"; fi };

# Find source file - add support for source code line number to existing ffind-style fct
alias sff='_sfind'
_sfind() {
	local F="${1:-*}"
	shift
	local FILE="${F%%:*}"
	local LINE="${F#*:}"; LINE="${LINE%%:*}"; [ "$LINE" = "$F" ] && LINE=""
	local EOL="\n" NULL="-0"
	if 	[ "${FARGS%%-0*}" != "$FARGS" ] ||
		[ "${FARGS%%-print0*}" != "$FARGS" ] ||
		[ "${*%%-0*}" != "$*" ] ||
		[ "${*%%-print0*}" != "$*" ]; then
			EOL="\0"; NULL=""
	fi
	__sfind "$FILE" $NULL "$@" | xargs -r0 printf "%s${LINE:+:$LINE}${EOL}"
}
# Hook either __fdfind or _ffind
if command -v __fdfind >/dev/null; then
	_F="$(type __fdfind 2>/dev/null | head -n -1 | tail -n +4)"
	eval "__sfind() { ${_F:-true}; }"
	__fdfind() { _sfind "$@"; }
	unset _F
elif command -v _ffind >/dev/null; then
	_F="$(type _ffind 2>/dev/null | head -n -1 | tail -n +4)"
	eval "__sfind() { ${_F:-true}; }"
	_ffind() { _sfind "$@"; }
	unset _F
else
	unset -f _sfind
fi

# Grep based code search
_dgrep1()   { local A="$2" B="$1" C="$3"; shift $(($#<3?$#:3)); (set -f; FARGS="${_DG1EXCLUDE} $@" _fgrep1 "$A" "${C:-.}/$B"); }
_dgrep2()   { local A="$2" B="$1" C="$3"; shift $(($#<3?$#:3)); (set -f; _fgrep2 "$A" ${_DG2EXCLUDE} "$@" "${C:-.}/$B"); }
_dgrep3()   { local A="$2" B="$1" C="$3"; shift $(($#<3?$#:3)); (set -f; git grep -nE ${GCASE} ${GARGS} "$@" "$A" -- $(_fglob "$B" "${C:-.}/*" " ")); }
_dgrep4()   { local A="$2" B="$1" C="$3"; shift $(($#<3?$#:3)); (set -f; _rgrep "$A" "${C:-.}/($B)" ${GCASE} "$@"); }
_dgrep()    { if command -v _rgrep >/dev/null; then _dgrep4 "$@"; elif git_exists "$3"; then _dgrep3 "$@"; else _dgrep1 "$@"; fi; }
_DG1EXCLUDE=""
_DG2EXCLUDE="--exclude-dir=.git --exclude-dir=.svn"
_DGEXT_C="*.c|*.cpp|*.cc"
_DGEXT_H="*.h|*.hpp"
_DGEXT_V="*.vhd|*.v|*.sv"
_DGEXT_PY="*.py"
_DGEXT_RUST="*.rs"
_DGEXT_SCONS="SConstruct|SConscript|sconstruct|sconscript"
_DGEXT_CMAKE="CMakeLists.txt|cmakelists.txt|*.cmake"
_DGEXT_MAKE="*.mk|Makefile|makefile|GNUmakefile|gnumakefile|*.make"
_DGEXT_MK="$_DGEXT_MAKE|$_DGEXT_CMAKE|$_DGEXT_SCONS"
_DGEXT_ASM="*.inc|*.S|*.s|*.asm|*.ASM"
_DGEXT_MATLAB="*.m"
_DGEXT_XML="*.xml"
_DGEXT_TEX="*.tex"
_DGEXT_SHELL="*.sh"
_DGEXT_REF="$_DGEXT_C|$_DGEXT_H|$_DGEXT_V|$_DGEXT_PY|$_DGEXT_RUST|$_DGEXT_SCONS|$_DGEXT_MK|$_DGEXT_ASM|$_DGEXT_MATLAB|$_DGEXT_XML|$_DGEXT_SHELL"
alias     _c='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_C"'
alias     _h='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_H"'
alias     _v='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_V"'
alias     ch='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_C|$_DGEXT_H"'
alias     py='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_PY"'
alias     _r='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_RUST"'
alias     mk='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_MK"'
alias    asm='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_ASM"'
alias     _m='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_MATLAB"'
alias    xml='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_XML"'
alias    tex='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_TEX"'
alias  shell='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_SHELL"'
alias    ref='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dgrep "$_DGEXT_REF"'
alias     ic='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_C"'
alias     ih='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_H"'
alias     iv='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_V"'
alias    ich='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_C|$_DGEXT_H"'
alias    ipy='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_PY"'
alias     ir='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_RUST"'
alias    imk='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_MK"'
alias   iasm='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_ASM"'
alias     im='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_MATLAB"'
alias   ixml='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_XML"'
alias   itex='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_TEX"'
alias ishell='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_SHELL"'
alias   iref='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dgrep "$_DGEXT_REF"'

# Grep based code block search
_dsearch1() { local A="$1"; local B="$2"; shift $(min 2 $#); (set -f; GARGS=-E _dgrep1 $_DGEXT_REF "${A//NAME/$B}" "$@"); } # Single line
_dsearch2() { local A="$1"; local B="$2"; shift $(min 2 $#); (set -f; GARGS="-Ezo --color=always" _dgrep1 $_DGEXT_REF "${A//NAME/$B}" "$@" | xargs -r0 -n1; echo); } # Multiline
_dsearch3() { local A="$1"; local B="$2"; shift $(min 2 $#); (set -f; _rgrep "${A//NAME/$B}" $_DGEXT_REF -U ${GCASE}); }
_dsearch() { if command -v _rgrep >/dev/null; then _dsearch3 "$@"; else _dsearch2 "$@"; fi; }
#_DGREGEX_FUNC='\S*\s*NAME\s*\(\s*($|\S+\s+\S+|void)' # Single line
_DGREGEX_FUNC='NAME\s*\([^\n;]*\)\s*\{' # Multiline
# _DGREGEX_VAR='^[^\(]*\S+\s*(\*|&)*\s*NAME\s*(=.+|\(\S+\)|\[.+\])?\s*(;|,)' # Single line
_DGREGEX_VAR='[\w\*]+\s*NAME[\s\n]*(=[^;=]+)?;' # Multiline
_DGREGEX_STRUCT='(struct|union|enum|class)\s*NAME\s*(\{|$)'
_DGREGEX_TYPEDEF='(typedef\s+\w+\s+NAME)|(^\s*NAME\s*;)'
_DGREGEX_DEFINE='(#define\s+NAME)|(^\s*NAME\s*,)|(^\s*NAME\s*=.*,)'
_DGREGEX_ALL="($_DGREGEX_FUNC)|($_DGREGEX_VAR)|($_DGREGEX_STRUCT)|($_DGREGEX_TYPEDEF)|($_DGREGEX_DEFINE)"
alias      def='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dsearch "$_DGREGEX_ALL"'
alias      var='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dsearch "$_DGREGEX_VAR"'
alias     func='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dsearch "$_DGREGEX_FUNC"'
alias   struct='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dsearch "$_DGREGEX_STRUCT"'
alias   define='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dsearch "$_DGREGEX_DEFINE"'
alias  typedef='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=   GARGS= _dsearch "$_DGREGEX_TYPEDEF"'
alias     idef='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dsearch "$_DGREGEX_ALL"'
alias     ivar='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dsearch "$_DGREGEX_VAR"'
alias    ifunc='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dsearch "$_DGREGEX_FUNC"'
alias  istruct='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dsearch "$_DGREGEX_STRUCT"'
alias  idefine='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dsearch "$_DGREGEX_DEFINE"'
alias itypedef='FCASE= FTYPE=  FXTYPE= FARGS= GCASE=-i GARGS= _dsearch "$_DGREGEX_TYPEDEF"'

# Dev replace
_DSEXCLUDE="-not -path \*/.svn\* -and -not -path \*/.git\* -and -not -type l"
#~ _DSEXCLUDE="-not -path '*/.*' -and -not -type l" # issue with quotes
alias  hhr='FCASE=   FTYPE= FXTYPE= FARGS= SFILES="$_DGEXT_REF" SEXCLUDE="$_DSEXCLUDE" SNOCONFIRM=1 _fsed'
alias ihhr='FCASE=-i FTYPE= FXTYPE= FARGS= SFILES="$_DGEXT_REF" SEXCLUDE="$_DSEXCLUDE" SNOCONFIRM=1 _fsed'
alias  hhc='FCASE=   FTYPE= FXTYPE= FARGS= SFILES="$_DGEXT_C|$_DGEXT_H" SEXCLUDE="$_DSEXCLUDE" SNOCONFIRM=1 _fsed'
alias ihhc='FCASE=-i FTYPE= FXTYPE= FARGS= SFILES="$_DGEXT_C|$_DGEXT_H" SEXCLUDE="$_DSEXCLUDE" SNOCONFIRM=1 _fsed'

###########
# Ctags based search
ctags_ls() {
	local TYPE="${1:+--c-kinds='$1'}" # use ctags --list-kinds=c
	local NAME="${2:+| awk '${ACASE:+BEGIN{IGNORECASE=1\}} \$1 ~ /$2/ {\$1=\"\033[1;31m\" \$1 \"\033[0m\"; printf \$0\"\n\"}'}"
	#local NAME="${2:+| grep ${GCASE} '$2'}"
	local FILES="${3:-*.(cpp|c|h|hpp|hh)$}"
	FARGS=-0 ff "$FILES" | eval xargs -r0 ctags -x --file-scope=no "$TYPE" "$NAME" 2>/dev/null
}

if command -v ctags >/dev/null; then
	alias      def='ACASE=   ctags_ls ""'
	alias      var='ACASE=   ctags_ls vl'
	alias      loc='ACASE=   ctags_ls l'
	alias     glob='ACASE=   ctags_ls v'
	alias     func='ACASE=   ctags_ls f'
	alias    proto='ACASE=   ctags_ls p'
	alias     enum='ACASE=   ctags_ls e'
	alias    class='ACASE=   ctags_ls c'
	alias   struct='ACASE=   ctags_ls s'
	alias    union='ACASE=   ctags_ls u'
	alias   member='ACASE=   ctags_ls m'
	alias  typedef='ACASE=   ctags_ls t'
	alias   extern='ACASE=   ctags_ls x'
	alias   define='ACASE=   ctags_ls d'
	alias    macro='ACASE=   ctags_ls d'

	alias     idef='ACASE=-i ctags_ls ""'
	alias     ivar='ACASE=-i ctags_ls vl'
	alias     iloc='ACASE=-i ctags_ls l'
	alias    iglob='ACASE=-i ctags_ls v'
	alias    ifunc='ACASE=-i ctags_ls f'
	alias   iproto='ACASE=-i ctags_ls p'
	alias    ienum='ACASE=-i ctags_ls e'
	alias   iclass='ACASE=-i ctags_ls c'
	alias  istruct='ACASE=-i ctags_ls s'
	alias   iunion='ACASE=-i ctags_ls u'
	alias  imember='ACASE=-i ctags_ls m'
	alias itypedef='ACASE=-i ctags_ls t'
	alias  iextern='ACASE=-i ctags_ls x'
	alias  idefine='ACASE=-i ctags_ls d'
	alias   imacro='ACASE=-i ctags_ls d'
fi

###########
# Gcc/g++/clang list macros & definitions for single files
gcc_ls_macros() {
	gcc "$@" -dM -E - < /dev/null
}
gpp_ls_macros() {
	g++ "$@" -dM -E - < /dev/null
}
clang_ls_macros() {
	clang "$@" -dM -E - < /dev/null
}

###########
# Parallel make (needs ipcmd tool)
# https://code.google.com/p/ipcmd/wiki/ParallelMake
pmake() {
	# Call make protected by semaphores when ipcmd is available
	# Otherwise call make directly
	if command -v ipcmd >/dev/null; then
		local IPCMD_SEMID="$(ipcmd semget)"
		local AR="ipcmd semop -s $IPCMD_SEMID -u -1 : ar"
		local RANLIB="ipcmd semop -s $IPCMD_SEMID -u -1 : ranlib"
		local PYTHON="ipcmd semop -s $IPCMD_SEMID -u -1 : python"
		local TRAP="ipcrm -s '$IPCMD_SEMID'; trap INT"
		ipcmd semctl -s "$IPCMD_SEMID" setall 1
		trap "ipcrm -s '$TRAP'" INT
		command make AR="$AR" RANLIB="$RANLIB" PYTHON="$PYTHON" "$@"
		local RETCODE=$?
		eval "$TRAP"
		return $RETCODE
	else
		make "$@"
	fi
}

# Tab vs spaces
space2tab() {
	local FILES="${1:?No files defined...}"
	local TABSIZE="${2:-4}"
	local TABNUM="${3:-10}"
	_ffind "$FILES" -type f -print0 | xargs -r0 -- sh -c '
		TABSIZE="$1"
		TABNUM="$2"
		shift 2
		for FILE; do
			for N in $(seq "$TABNUM" -1 1); do
				sed -r -i -e "s/^(\t*)( {$TABSIZE})/\1\t/" "$FILE"
			done
		done
	' _ "$TABSIZE" "$TABNUM"
}
tab2space() {
	local FILES="${1:?No files defined...}"
	local TABSIZE="${2:-4}"
	local TABNUM="${3:-10}"
	local SPACES=""
	for N in $(seq $TABSIZE); do SPACES="${SPACES} "; done
	_ffind "$FILES" -type f -print0 | xargs -r0 -- sh -c '
		TABSIZE="$1"
		TABNUM="$2"
		SPACES="$3"
		shift 3
		for FILE; do
			for N in $(seq "$TABNUM" -1 1); do
				sed -r -i -e "s/^( *)\t/\1$SPACES/" "$FILE"
			done
		done
	' _ "$TABSIZE" "$TABNUM" "$SPACES"
}

# Uncrustify
uncrust() {
	command -v uncrustify >/dev/null 2>&1 && echo "ERROR: cannot find uncrustify..." && return 1
	local CFG="${XDG_CONFIG_HOME:-$HOME/.config}/uncrustify/${2:-$(uncrustify --version)}.cfg"
	find "${1:?No source folder specified...}" -type f -regex '.*\.\(c\|h\|cpp\|cc\|hpp\)' -print0 | xargs -r0 -n1 -- uncrustify -c "$CFG" --no-backup -f
}

# Addr2line wrapper
addr2line_absolute_addr() {
	local BINARY="${1:?No binary specified...}"
	local ENTRYPOINT_ADDR="${2:?No entrypoint base address specified...}"
	local ENTRYPOINT_OFFSET="${3:?No entrypoint relative offset specified...}"
	local BASE_OFFSET="$(($ENTRYPOINT_ADDR - $ENTRYPOINT_OFFSET))"
	local ADDR REL_ADDR
	shift 3
	echo "Using base offset = $(printf '0x%x' "$BASE_OFFSET")"
	for ADDR in "${@:?No absolute address specified...}"; do
		REL_ADDR="$(($ADDR - $BASE_OFFSET))"
		echo "Convert address $(printf '0x%x' "$ADDR") to $(printf '0x%x' "$REL_ADDR")"
		command addr2line -p -e "$BINARY" $(printf '0x%x' $((REL_ADDR)))
	done
}

addr2line() {
	local BINARY="${1:?No binary specified...}"
	local ADDR
	shift
	for ADDR in "${@:?No relative address specified...}"; do
		command addr2line -p -e "$BINARY" "${ADDR}"
	done
}

addr2line_gdb() {
	local BINARY="${1:?No binary specified...}"
	local ADDR
	shift
	for ADDR in "${@:?No relative address specified...}"; do
		command gdb -q "$BINARY" -ex "info line *${ADDR}" -ex quit
	done
}

# Validate yaml
validate_yaml() {
	local FILE="${1:?No yaml file specified...}"
	if command -v ruby >/dev/null; then
		echo "Using ruby -ryaml..."
		ruby -ryaml -e "p YAML.load(STDIN.read)" < "$FILE"
	elif command -v python >/dev/null; then
		echo "Using python pyyaml..."
		if ! python -c 'import pyyaml' >/dev/null 2>&1 && command -v pip >/dev/null; then
			pip install pyyaml
		fi
		python -c 'import yaml, sys; print(yaml.safe_load(sys.stdin))' < "$FILE"
	else
		echo >&2 "No way to check yaml syntax..."
		return 1
	fi
}

validate_json() {
	local FILE="${1:?No yaml file specified...}"
	if command -v ruby >/dev/null; then
		echo "Using jq empty..."
		jq empty "$FILE" && echo valid || echo invalid
	else
		echo >&2 "No way to check json syntax..."
		return 1
	fi
}
