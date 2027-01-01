#!/bin/bash
set -uo pipefail

PASS=0
FAIL=0
EXPECTED_VERSION="${EXPECTED_VERSION:-1.2.0}"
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
cd "$TEST_HOME" || exit 1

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
check "trash dir created" test -d "$TEST_HOME/.trash"

echo "Test 7: File in trash"
matches=("$TEST_HOME"/.trash/basic.txt-*)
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
ERR_OUT=$(run_script nonexistent.txt <<< y 2>&1 || true)
check "nonexistent warning" grep -q "does not exist" <<< "$ERR_OUT"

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
if run_script -c <<< y && [ -d "$TEST_HOME/.trash" ]; then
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
mkdir -p "$TEST_HOME/.trash/nested-2026-12-31_12-00-00"
echo "nested payload" > "$TEST_HOME/.trash/nested-2026-12-31_12-00-00/nested-item"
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

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
if [ "$FAIL" -eq 0 ]; then
    echo "ALL TESTS PASSED"
    exit 0
fi
echo "SOME TESTS FAILED"
exit 1
