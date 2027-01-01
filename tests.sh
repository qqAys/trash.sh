#!/bin/bash
set -uo pipefail

PASS=0
FAIL=0
EXPECTED_VERSION="${EXPECTED_VERSION:-1.2.1}"
pass() { PASS=$((PASS+1)); echo "  PASS: $1"; }
fail() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }

check() {
    local description="$1"
    shift
    if "$@"; then
        pass "$description"
    else
        fail "$description"
    fi
}

TEST_HOME=$(mktemp -d) || exit 1
trap '/bin/rm -rf -- "$TEST_HOME"' EXIT
SCRIPT="$TEST_HOME/trash.sh"
cp "$(dirname "$0")/trash.sh" "$SCRIPT" || exit 1
chmod +x "$SCRIPT" || exit 1
cd -P "$TEST_HOME" || exit 1
TEST_HOME=$PWD
STORE="$TEST_HOME/.trash-sh"

run_script() {
    HOME="$TEST_HOME" "$SCRIPT" "$@"
}

echo "=== trash.sh Tests ==="

echo "Test 1: --dry-run"
echo "content" > test_dry.txt
if run_script --dry-run test_dry.txt && [ -f test_dry.txt ]; then
    pass "dry-run preserved file"
else
    fail "dry-run failed or deleted file"
fi

echo "Test 2: --version"
if v=$(run_script --version 2>&1) && [ "$v" = "trash.sh v$EXPECTED_VERSION" ]; then
    pass "version correct"
else
    fail "expected trash.sh v$EXPECTED_VERSION, got: $v"
fi

echo "Test 3: --help"
if HELP_OUT=$(run_script --help 2>&1) && grep -q "dry-run" <<< "$HELP_OUT"; then
    pass "help mentions dry-run"
else
    fail "help missing"
fi

echo "Test 4: No args"
if ERR_OUT=$(run_script 2>&1); then
    fail "no-args command unexpectedly succeeded"
else
    check "no-args error" grep -q "No files" <<< "$ERR_OUT"
fi

echo "Test 5: Basic deletion"
echo "test" > basic.txt
if run_script basic.txt <<< y && [ ! -e basic.txt ]; then
    pass "file deleted"
else
    fail "file not deleted"
fi

echo "Test 6: Trash dir"
check "trash dir created" test -d "$STORE"

echo "Test 7: File in trash"
matches=("$STORE"/*/item)
check "file in trash with correct content" grep -qx "test" "${matches[0]}"

echo "Test 8: --list"
if LIST_OUT=$(run_script --list 2>&1) && grep -q "basic.txt" <<< "$LIST_OUT"; then
    pass "list shows items"
else
    fail "list empty"
fi

echo "Test 9: Unknown flag"
if ERR_OUT=$(run_script --invalid 2>&1); then
    fail "unknown flag unexpectedly succeeded"
else
    check "unknown flag error" grep -q "Unknown option" <<< "$ERR_OUT"
fi

echo "Test 10: Non-existent file"
if ERR_OUT=$(run_script nonexistent.txt <<< y 2>&1); then
    fail "missing input returned success"
else
    check "nonexistent warning" grep -q "does not exist" <<< "$ERR_OUT"
fi

echo "Test 11: File with spaces"
echo "content" > "file with spaces.txt"
if run_script "file with spaces.txt" <<< y && [ ! -e "file with spaces.txt" ]; then
    pass "spaces file deleted"
else
    fail "spaces file not deleted"
fi

echo "Test 12: Dir deletion"
mkdir -p testdir
echo "nested" > testdir/nested.txt
if run_script testdir <<< y && [ ! -e testdir ]; then
    pass "dir deleted"
else
    fail "dir not deleted"
fi

echo "Test 13: Clear preserves dir"
if run_script -c <<< y && [ -d "$STORE" ]; then
    pass "trash dir preserved"
else
    fail "trash clear failed or removed dir"
fi

echo "Test 14: Empty trash message"
if LIST_OUT=$(run_script --list 2>&1) && grep -q "empty" <<< "$LIST_OUT"; then
    pass "empty trash message"
else
    fail "empty trash msg"
fi

echo "Test 15: Multiple files"
echo "a" > m1.txt
echo "b" > m2.txt
if run_script m1.txt m2.txt <<< y && [ ! -e m1.txt ] && [ ! -e m2.txt ]; then
    pass "multi deleted"
else
    fail "multi not all deleted"
fi

echo "Test 16: --version exit 0"
check "version exits 0" run_script --version

echo "Test 17: Positional --dry-run"
echo "content" > positional.txt
if run_script positional.txt --dry-run && [ -f positional.txt ]; then
    pass "positional dry-run preserved file"
else
    fail "positional dry-run failed or deleted file"
fi

echo "Test 18: Restore file with timestamp removed"
if run_script --restore m1.txt <<< y && grep -qx "a" m1.txt; then
    pass "restored file with original name and content"
else
    fail "restore failed"
fi

echo "Test 19: Restore nested trash entry"
mkdir nested
echo "nested payload" > nested/nested-item
run_script nested <<< y || exit 1
if run_script --restore nested-item <<< y && grep -qx "nested payload" nested-item; then
    pass "nested trash item restored"
else
    fail "nested restore failed"
fi

echo "Test 20: Escape backslashes and quotes in display"
special='back\slash"quote.txt'
echo "content" > "$special"
if PREVIEW=$(run_script --dry-run "$special") &&
    grep -Fq 'back\\slash\"quote.txt' <<< "$PREVIEW" &&
    [ -f "$special" ]; then
    pass "display escaped special characters without moving the file"
else
    fail "incorrect filename escaping"
fi

# Each regression case runs in a new HOME. Explicit assertions also run on Bash 3.
begin_case() {
    sandbox=$(mktemp -d "$TEST_HOME/case.XXXXXXXX") || exit 1
    label=$1
}
isolate() {
    set -e
    cd "$sandbox" || exit 1
    TEST_HOME=$PWD
    STORE="$TEST_HOME/.trash-sh"
}
# Putting the subshell in an if-condition would disable errexit inside it.
end_case() {
    if [[ $1 == 0 ]]; then
        pass "$label"
    else
        cat "$sandbox/output.log"
        fail "$label"
    fi
}
reject() {
    if run_script "$@" <<< y; then echo "Unexpected success: $*"; return 1; fi
}
private_store() {
    mkdir -p .Trash .trash
    echo keep > .Trash/finder
    echo keep > .trash/legacy
    echo junk > expendable
    run_script expendable <<< y
    run_script -c <<< y
    grep -qx keep .Trash/finder
    grep -qx keep .trash/legacy
    [[ $(run_script --list) == *empty* ]]
}
redirected_store() {
    mkdir .Trash
    touch .Trash/file input
    ln -s .Trash .trash-sh
    reject -c
    reject input
    [[ -f .Trash/file && -f input ]]
}
broken_links() {
    mkdir a b
    ln -s missing1 a/link
    ln -s missing2 b/link
    run_script a/link b/link <<< y
    run_script -r link <<< y
    [[ $(readlink b/link) == missing2 && ! -L a/link ]]
    run_script -r link <<< y
    [[ $(readlink a/link) == missing1 ]]
}
exact_restore() {
    mkdir z-folder
    echo wanted > readme
    echo other > readme-z
    echo nested > z-folder/readme-notes
    run_script readme readme-z z-folder <<< y
    run_script -r readme <<< y
    grep -qx wanted readme
    [[ ! -e readme-z && ! -e readme-notes ]]
}
same_names() {
    mkdir a b
    echo first > a/report
    echo second > b/report
    run_script a/report b/report <<< y
    run_script -r report <<< y
    grep -qx second b/report
    [[ ! -e a/report && ! -e report ]]
    run_script -r report <<< y
    grep -qx first a/report
}
select_id() {
    mkdir a b
    touch a/file b/file
    run_script a/file b/file <<< y
    local id
    id=$(run_script --list | awk 'NR==1 {print $1}')
    run_script --restore-id "$id" <<< y
    [[ -f a/file && ! -e b/file ]]
    reject --restore-id ../b
}
conflicts() {
    echo old > name
    run_script name <<< y
    echo new > name
    reject -r name
    grep -qx new name
    mv name newer
    ln -s nowhere name
    reject -r name
    [[ -L name ]]
    unlink name
    mkdir name
    reject -r name
    rmdir name
    run_script -r name <<< y
    grep -qx old name
}
missing_parent() {
    mkdir src other
    touch src/file
    run_script src/file <<< y
    rmdir src
    reject -r file
    ln -s other src
    reject -r file
    [[ ! -e other/file ]]
    unlink src
    mkdir src
    run_script -r file <<< y
    [[ -f src/file ]]
}
odd_names() {
    local n
    for n in '--dry-run' '-c' 'a[bc]*?' $'two\nlines\n' '含 空格'; do
        echo payload > "$n"
        run_script -- "$n" <<< y
        [[ ! -e "$n" ]]
        run_script --restore "$n" <<< y
        grep -qx payload < "$n"
    done
}
ambiguous_nested() {
    mkdir a b
    touch a/same b/same
    run_script a b <<< y
    reject -r same
    [[ ! -e same ]]
    run_script -r a <<< y
    run_script -r b <<< y
    [[ -f a/same && -f b/same ]]
}
dry_run() {
    touch file
    run_script file -n
    [[ -f file && ! -e "$STORE" ]]
    DRY_RUN=0 run_script file <<< n
    [[ -f file && ! -e "$STORE" ]]
    reject file missing
    [[ -f file ]]
}
clear_errors() {
    mkdir -p .trash-sh
    touch .trash-sh/unowned own
    run_script own <<< y
    reject --clear
    [[ -f .trash-sh/unowned ]]
    run_script -r own <<< y
    [[ -f own ]]
}
cancel_clear() {
    touch original
    run_script original <<< y
    reject --clear --dry-run
    run_script --clear <<< n
    run_script -r original <<< y
    [[ -f original ]]
}
protected_paths() {
    touch data
    run_script data <<< y
    reject "$STORE"
    reject "$STORE"/*/item
    reject "$TEST_HOME"
    reject .
    reject ..
    run_script -r data <<< y
    [[ -e data ]]
}
many_entries() {
    local i
    for i in {1..25}; do touch "file-$i"; done
    run_script file-* <<< y
    [[ $(run_script -l | wc -l) -eq 25 ]]
    run_script --clear <<< y
    [[ $(run_script -l) == *empty* ]]
}
stale_clear() {
    mkdir bin
    printf '%s\n' '#!/bin/bash' 'echo 20270102T123456Z' > bin/date
    chmod +x bin/date
    export PATH="$PWD/bin:$PATH"
    echo old > first
    run_script first <<< y
    local old_id new_id
    old_id=$(run_script -l | awk 'NR==1 {print $1}')
    run_script -r first <<< y
    echo fresh > second
    run_script second <<< y
    new_id=$(run_script -l | awk 'NR==1 {print $1}')
    [[ -n "$new_id" && "$old_id" != "$new_id" ]]
    reject --restore-id "$old_id"
    run_script -r second <<< y
    grep -qx fresh second
}
begin_case "same-second replacement cannot reuse a pending clear ID"
(isolate; stale_clear) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "Finder and legacy trash are untouched"
(isolate; private_store) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "symlinked store is rejected"
(isolate; redirected_store) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "same-name dangling links survive independently"
(isolate; broken_links) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "exact basename wins over prefixes and nested paths"
(isolate; exact_restore) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "latest duplicate restores to its own path"
(isolate; same_names) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "select older item by ID"
(isolate; select_id) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "restore never overwrites files, links or directories"
(isolate; conflicts) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "missing or redirected parent keeps the entry recoverable"
(isolate; missing_parent) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "literal flags, globs, newlines and Unicode round-trip"
(isolate; odd_names) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "ambiguous nested names fail safely"
(isolate; ambiguous_nested) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "dry run writes nothing and environment cannot skip confirmation"
(isolate; dry_run) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "clear refuses unrecognized entries"
(isolate; clear_errors) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "extra flags and cancelled clear preserve items"
(isolate; cancel_clear) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "store and ancestors cannot be trashed"
(isolate; protected_paths) >"$sandbox/output.log" 2>&1
end_case "$?"
begin_case "clear handles more than 20 entries"
(isolate; many_entries) >"$sandbox/output.log" 2>&1
end_case "$?"

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
if [ "$FAIL" -eq 0 ]; then
    echo "ALL TESTS PASSED"
    exit 0
fi
echo "SOME TESTS FAILED"
exit 1
