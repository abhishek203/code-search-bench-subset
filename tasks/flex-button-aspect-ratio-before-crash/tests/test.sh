#!/usr/bin/env bash
set -uo pipefail
shopt -s extglob

EXPECTED="ancestor_facts_from_parent"
ALSO_ACCEPT=()
ANSWER_FILE="${1:-/app/answer.txt}"
REWARD="${REWARD_FILE:-/logs/verifier/reward.txt}"

mkdir -p "$(dirname "$REWARD")"

if [ ! -f "$ANSWER_FILE" ]; then
  echo "FAIL: $ANSWER_FILE does not exist"
  echo 0 > "$REWARD"
  exit 0
fi

raw=$(<"$ANSWER_FILE")
strip_chars=$' \t\r\n`\'"'
got="${raw##*([$strip_chars])}"
got="${got%%*([$strip_chars])}"
got="${got%"()"}"
# One qualified name (Class::name, pkg.name, obj->name, Class#name, file.ext:name) is the same answer
# as the bare name. Anything else (lists, prose) is taken as written.
ident='[A-Za-z_][A-Za-z0-9_!?]*'
qualified="^([A-Za-z0-9_./-]+\.[A-Za-z]{1,5}(::|:))?${ident}((::|\.|->|#)${ident})*$"
bare="$got"
if [[ "$got" =~ $qualified ]]; then
  bare="${got##*::}"
  bare="${bare##*->}"
  bare="${bare##*#}"
  bare="${bare##*.}"
  bare="${bare##*:}"
fi

ok=0
for want in "$EXPECTED" ${ALSO_ACCEPT[@]+"${ALSO_ACCEPT[@]}"}; do
  if [ "$got" = "$want" ] || [ "$bare" = "$want" ]; then ok=1; fi
done

if [ "$ok" = 1 ]; then
  echo "PASS: $EXPECTED"
  echo 1 > "$REWARD"
else
  echo "FAIL: expected '$EXPECTED', got '$got'"
  echo 0 > "$REWARD"
fi
