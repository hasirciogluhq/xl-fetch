#!/usr/bin/env bash
# What CI runs: the tests at -O0, -O2 and -O3, a program that depends on the package (test/consumer), which is run, and the
# examples, which are only built. The parts are independent and run side by side, up to half the number of CPUs, because some
# tests measure time.
set -u
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cpus=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo "${NUMBER_OF_PROCESSORS:-2}")
jobs_at_once=$((cpus / 2 > 0 ? cpus / 2 : 1))
xl pkg install || exit 1

# part NAME COMMAND...: runs the command with its output kept in $work/NAME
part() {
  local name=$1
  shift
  while [ "$(jobs -rp | wc -l)" -ge "$jobs_at_once" ]; do wait -n 2>/dev/null || sleep 1; done
  ( "$@" >"$work/$name.log" 2>&1; echo $? >"$work/$name.status" ) &
}

for opt in O0 O2 O3; do part "test-$opt" timeout 600 xl test -j 2 "-$opt"; done

# A program that depends on the package, built as xl builds it for a user: the package is a module of its own, without
# the test code.
src=$PWD/src
if command -v cygpath >/dev/null; then src=$(cygpath -m "$src"); fi
consumer() {
  xl build test/consumer/main.xl -M "github.com/hasirciogluhq/xl-fetch=$src" -o "$work/consumer.exe" && "$work/consumer.exe"
}
part consumer consumer
for src_file in examples/*.xl; do
  name=$(basename "$src_file" .xl)
  part "example-$name" xl build "$src_file" -o "$work/$name.exe"
done
wait

fail=0
for status in "$work"/*.status; do
  name=$(basename "$status" .status)
  if [ "$(cat "$status")" = 0 ]; then
    echo "ok   $name $(grep -E "^Tests|^consumer" "$work/$name.log" | tr -s ' ' | tr '\n' ' ')"
  else
    echo "FAIL $name"
    grep -m 40 -E "^(error|warning)|-->|<=======|panic|assert|expected| FAIL|✗|x " "$work/$name.log" || tail -n 40 "$work/$name.log"
    fail=1
  fi
done
exit $fail
