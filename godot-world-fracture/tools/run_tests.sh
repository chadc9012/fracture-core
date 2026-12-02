#!/bin/bash
# Runs Godot tests one at a time, each with its own user:// (XDG_DATA_HOME), so a test that writes the profile can't
# spoil the next. A test that fails is run once more: failing twice is FAIL, passing the second time is FLAKY.
#   tools/run_tests.sh <out dir> <test> [<test> ...]      (from godot-world-fracture/, `godot` on the PATH or $GODOT_BIN)
# Writes <out dir>/results.tsv (status, test, seconds, failed checks) and <out dir>/logs/<test>.log.
# A test passes when Godot exits 0 and no line starts with "FAIL". tests/net/* need the realtime stand-in
# (python3 tests/net/realtime_mock.py 4501 &, which needs `pip install websockets`). Each test gets TEST_TIMEOUT seconds
# (default 1500; beta_run, the longest, takes about 12 minutes).
out=$1; shift
G=${GODOT_BIN:-godot}
TO=${TEST_TIMEOUT:-1500}
mkdir -p "$out/logs" "$out/home"
: > "$out/results.tsv"

run_one() {   # <test> <log> -> echoes "status seconds fails"
	local t=$1 log=$2 start rc fails
	export XDG_DATA_HOME="$out/home/$(echo "$t" | tr '/' '_')"
	rm -rf "$XDG_DATA_HOME"; mkdir -p "$XDG_DATA_HOME"
	start=$(date +%s)
	if [[ $t == *.tscn ]]; then
		timeout "$TO" "$G" --headless --path . "res://$t" > "$log" 2>&1
	else
		timeout "$TO" "$G" --headless --path . --script "res://$t" > "$log" 2>&1
	fi
	rc=$?
	fails=$(grep -cE "^FAIL" "$log")
	if [ $rc -eq 124 ]; then echo "TIMEOUT $(( $(date +%s) - start )) $fails"
	elif [ $rc -ne 0 ] || [ "$fails" -gt 0 ]; then echo "FAIL $(( $(date +%s) - start )) $fails"
	else echo "PASS $(( $(date +%s) - start )) 0"; fi
}

for t in "$@"; do
	log="$out/logs/$(echo "$t" | tr '/' '_').log"
	read -r st secs fails < <(run_one "$t" "$log")
	if [ "$st" != "PASS" ]; then
		mv "$log" "$log.first"
		read -r st2 secs2 fails2 < <(run_one "$t" "$log")
		if [ "$st2" = "PASS" ]; then st=FLAKY; else st=$st2; fails=$fails2; fi
		secs=$(( secs + secs2 ))
	fi
	printf "%s\t%s\t%s\t%s\n" "$st" "$t" "$secs" "$fails" >> "$out/results.tsv"
	echo "$st $t ${secs}s"
done
