#!/bin/sh
# Runs the same kernels on Cherry and on the engines found on this machine, and prints the best of RUNS runs side by side (ms).
# Usage: tests/cherry/bench/compare/run.sh   (RUNS=3 CHERRY=bin/cherry to change)
cd "$(dirname "$0")" || exit 1
RUNS=${RUNS:-3}
CHERRY=${CHERRY:-../../../../bin/cherry}
out=$(mktemp -d)
n=0
names=""

engine() {
  label=$1; shift
  n=$((n + 1))
  names="$names $label"
  i=0
  while [ $i -lt "$RUNS" ]; do
    "$@" 2>/dev/null | awk -F'\t' 'NF == 3 { print $1 "\t" $2 "\t" $3 }' >> "$out/$n.raw"
    i=$((i + 1))
  done
  awk -F'\t' '{ if (!($1 in m) || $2 < m[$1]) m[$1] = $2; if (!($1 in o)) { o[$1] = ++k; nm[k] = $1; c[$1] = $3 } }
    END { for (j = 1; j <= k; j++) print nm[j] "\t" m[nm[j]] "\t" c[nm[j]] }' "$out/$n.raw" > "$out/$n.txt"
}

engine "cherry" "$CHERRY" run bench.as
command -v lua >/dev/null && engine "lua" lua bench.lua
command -v luajit >/dev/null && engine "luajit-int" luajit -joff bench.lua
command -v luajit >/dev/null && engine "luajit" luajit bench.lua
command -v node >/dev/null && engine "node-int" node --jitless bench.js
command -v node >/dev/null && engine "node" node bench.js

printf "%-15s" "ms (lower wins)"
for l in $names; do printf "%12s" "$l"; done
printf "\n"
paste "$out"/[0-9]*.txt | awk -F'\t' -v n="$n" '{
  printf "%-15s", $1
  for (j = 0; j < n; j++) printf "%12s", $(2 + j * 3)
  bad = 0
  for (j = 1; j < n; j++) if ($(3 + j * 3) != $3) bad = 1
  if (bad) printf "   <- results differ"
  printf "\n"
}'
rm -rf "$out"
