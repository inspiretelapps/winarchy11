#!/bin/bash
# bounded.sh max-bytes command...: run a command for Bounded.qml.
# Prints what the command printed, byte for byte, and exits 0. Prints nothing
# and fails when the command failed or printed more than max-bytes.
# Bounded.qml runs this under `timeout`, for what takes too long.
#
# bounded.sh max-bytes --file path: a regular file; one that is not there
#   counts as empty.
# bounded.sh max-bytes --tail path: the same, but only its last max-bytes.
max=$1; shift
case ${1:-} in
  --file | --tail)
    [[ -e $2 ]] || exit 0
    [[ -f $2 && -r $2 ]] || exit 1
    if [[ $1 == --tail ]]; then set -- tail -c "$max" -- "$2"; else set -- cat -- "$2"; fi ;;
  "") exit 1 ;;
esac

# Kept in a file without a name, gone when this ends however it ends: a
# variable would lose NUL bytes and the newlines at the end.
kept=$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/winarchy.XXXXXX") || exit 1
exec 3>"$kept" 4<"$kept" 5<"$kept"
rm -f -- "$kept"

"$@" </dev/null 2>/dev/null 3>&- 4<&- 5<&- | head -c "$((max + 1))" >&3
status=("${PIPESTATUS[@]}")
# Too much first: a command cut off by head fails too, but that is why.
(( $(wc -c <&4) <= max )) || exit 1
(( status[0] == 0 && status[1] == 0 )) || exit 1
cat <&5
