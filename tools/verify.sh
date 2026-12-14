#!/bin/zsh
set -eu
cd "${0:A:h:h}"
G=.tools/Godot.app/Contents/MacOS/Godot
mkdir -p builds/frames009
"$G" --headless --import >builds/import.log 2>&1
"$G" --headless --export-pack macOS builds/Razlivuha.pck >builds/pack.log 2>&1
if grep -E 'ERROR:|FAIL ' builds/{import,pack}.log; then exit 1; fi
modes=(check till stock econ payments empty supply cases boundary checkpoint restart cash008 update freight liquid010 simulation)
if [[ "${1:-}" == "--graphics" ]]; then modes+=(1280x720 1280x800 1920x1080); fi
modes+=(cycle)
for mode in "${modes[@]}"; do
  script=$mode
  flags=(--headless --quit-after 10)
  case "$mode" in
    payments|empty|supply|cases|boundary|checkpoint|restart) script=run_tests ;;
    *x*) script=graphics; flags=(--resolution "$mode" --fixed-fps 60 --disable-vsync --quit-after 1200) ;;
    cycle) flags=(--headless --max-fps 60 --quit-after 3300) ;;
  esac
  log="builds/$mode.log"
  "$G" "${flags[@]}" --main-pack builds/Razlivuha.pck -s "res://tests/$script.gd" -- "$mode" >"$log" 2>&1 || { cat "$log"; exit 1; }
  cat "$log"
  if [[ "$mode" == *x* ]]; then grep -q "GRAPH $mode true" "$log"; fi
  if grep -E 'ERROR:|FAIL ' "$log"; then exit 1; fi
  grep -Eq '50 rigs|OK$|true$' "$log"
done
if [[ "${1:-}" == "--graphics" ]]; then
for size in 1280x720 1280x800 1920x1080; do
  mkdir -p builds/frames009/$size
  "$G" --resolution "$size" --fixed-fps 60 --disable-vsync --quit-after 300 --main-pack builds/Razlivuha.pck -s res://tests/cash_view.gd >"builds/cash-$size.log" 2>&1
  cat "builds/cash-$size.log"
  grep -q "CASH VIEW $size true" "builds/cash-$size.log"
  if grep -E "ERROR:|FAIL " "builds/cash-$size.log"; then exit 1; fi
  cp /tmp/aft9_${size}_*.png builds/frames009/$size/
done
mkdir -p builds/frames009/after
"$G" --resolution 1280x720 --fixed-fps 60 --disable-vsync --quit-after 480 --main-pack builds/Razlivuha.pck -s res://tests/views009.gd -- "$PWD/builds/frames009/after" >builds/views009.log 2>&1
cat builds/views009.log
grep -q 'VIEWS true' builds/views009.log
if grep -E "ERROR:|FAIL " builds/views009.log; then exit 1; fi
fi
shasum -a 256 builds/Razlivuha.pck
if [[ "${1:-}" != "--graphics" ]]; then
  "$G" --headless --quit-after 620 --main-pack builds/Razlivuha.pck -s res://tests/views010.gd -- headless >builds/route010.log 2>&1
  grep -q 'VIEWS010 true' builds/route010.log
  if grep -E "ERROR:|FAIL " builds/route010.log; then exit 1; fi
  tail -1 builds/route010.log
  exit 0
fi
mkdir -p builds/frames010/after
"$G" --main-pack builds/Razlivuha.pck --resolution 1920x1080 --fixed-fps 60 --disable-vsync --quit-after 620 -s res://tests/views010.gd -- "$PWD/builds/frames010/after" >builds/view10-final.log 2>&1
cat builds/view10-final.log
grep -q 'VIEWS010 true' builds/view10-final.log
if grep -E "ERROR:|FAIL " builds/view10-final.log; then exit 1; fi
