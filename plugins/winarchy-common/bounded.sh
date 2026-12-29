#!/bin/bash
# bounded.sh max-bytes command...: run a command for Bounded.qml.
# Prints "ok" and then what the command printed, or nothing at all when that
# was more than max-bytes. Bounded.qml runs this under `timeout`, so what took
# too long prints nothing either.
#
# bounded.sh max-bytes --tail file: the last max-bytes of a regular file.
max=$1; shift
if [[ ${1:-} == --tail ]]; then
  [[ -f $2 && -r $2 ]] || exit 1
  set -- tail -c "$max" -- "$2"
fi
out=$("$@" </dev/null 2>/dev/null | head -c "$((max + 1))" | tr -d '\0')
LC_ALL=C
(( ${#out} <= max )) || exit 1
printf 'ok\n%s\n' "$out"
