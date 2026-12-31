#!/bin/bash
set -uo pipefail
PASS=0
FAIL=0
pass() { PASS=$((PASS+1)); echo "  PASS: $1"; }
fail() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }

TEST_HOME=$(mktemp -d)
SCRIPT="$TEST_HOME/trash.sh"
cp "$(dirname "$0")/trash.sh" "$SCRIPT"
chmod +x "$SCRIPT"
cd "$TEST_HOME"

echo "=== trash.sh Tests ==="

echo "Test 1: --dry-run does not delete"
echo "content" > "test_dry.txt"
HOME="$TEST_HOME" "$SCRIPT" --dry-run "test_dry.txt" > /dev/null 2>&1
[ -f "test_dry.txt" ] && pass "dry-run preserved file" || fail "dry-run deleted file"

echo "Test 2: --version"
v=$(HOME="$TEST_HOME" "$SCRIPT" --version 2>&1)
[ "$v" = "trash.sh v1.1.0" ] && pass "version correct" || fail "version: $v"

echo "Test 3: --help includes dry-run"
HELP_OUT=$(HOME="$TEST_HOME" "$SCRIPT" --help 2>&1)
echo "$HELP_OUT" | grep -q "dry-run" && pass "help mentions dry-run" || fail "help missing dry-run"

echo "Test 4: No args shows error"
ERR_OUT=$(HOME="$TEST_HOME" "$SCRIPT" 2>&1 || true)
echo "$ERR_OUT" | grep -q "No files" && pass "no-args error" || fail "no-args missing"

echo "=== Results: $PASS passed, $FAIL failed ==="
[ "$FAIL" -eq 0 ] && echo "ALL TESTS PASSED" || echo "SOME TESTS FAILED"
