#!/bin/zsh
# Runs the self-test's parts side by side (five at a time) and sums up.
# Logs: build/selftest_<part>.log. Exits 1 if any part fails or stops early.
cd "${0:A:h}/.."
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
PARTS=(${(z)$(sed -n 's/^const PARTS := \[\(.*\)\]/\1/p' tools/selftest.gd | tr -d '",')})
mkdir -p build
rm -f build/selftest_*.log(N)
print -l $PARTS | xargs -P 5 -I{} sh -c "$GODOT --path . --quit-after 170000 -- --selftest --part={} > build/selftest_{}.log 2>&1"
bad=0
for p in $PARTS; do
	r=$(grep "^SELFTEST" build/selftest_$p.log)
	if [[ "$r" == "SELFTEST PASSED" ]] && ! grep -qE "SCRIPT ERROR|Parse Error" build/selftest_$p.log; then
		echo "$p: passed"
	else
		bad=1; echo "$p: ${r:-stopped early}"; grep -E -A2 "FAIL:|SCRIPT ERROR|Parse Error" build/selftest_$p.log | head -20
	fi
done
[[ $bad == 0 ]] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
