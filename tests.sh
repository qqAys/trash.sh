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

# Test 1: --dry-run does not delete
echo "Test 1: --dry-run"
echo "content" > "test_dry.txt"
HOME="$TEST_HOME" "$SCRIPT" --dry-run "test_dry.txt" <<< "y"
[ -f "test_dry.txt" ] && pass "dry-run preserved file" || fail "dry-run deleted file"

# Test 2: --version correct
echo "Test 2: --version"
v=$(HOME="$TEST_HOME" "$SCRIPT" --version 2>&1)
[ "$v" = "trash.sh v1.1.1" ] && pass "version correct" || fail "version: $v"

# Test 3: --help includes dry-run
echo "Test 3: --help"
HOME="$TEST_HOME" "$SCRIPT" --help 2>&1 | grep -q "dry-run" && pass "help mentions dry-run" || fail "help missing"

# Test 4: No args shows error
echo "Test 4: No args"
ERR_OUT=$(HOME="$TEST_HOME" "$SCRIPT" 2>&1 || true)
echo "$ERR_OUT" | grep -q "No files" && pass "no-args error" || fail "no-args missing"

# Test 5: Basic file deletion
echo "Test 5: Basic deletion"
echo "test" > "basic.txt"
printf "y\n" | HOME="$TEST_HOME" "$SCRIPT" "basic.txt"
[ ! -f "basic.txt" ] && pass "file deleted" || fail "file not deleted"

# Test 6: Trash directory created
echo "Test 6: Trash dir"
[ -d "$TEST_HOME/.trash" ] && pass "trash dir created" || fail "trash dir missing"

# Test 7: File in trash with timestamp
echo "Test 7: File in trash"
ls "$TEST_HOME/.trash" | grep -q "basic.txt" && pass "file in trash" || fail "file not in trash"

# Test 8: --list shows items
echo "Test 8: --list"
HOME="$TEST_HOME" "$SCRIPT" --list 2>&1 | grep -q "basic.txt" && pass "list shows items" || fail "list empty"

# Test 9: Unknown flag error
echo "Test 9: Unknown flag"
ERR_OUT=$(HOME="$TEST_HOME" "$SCRIPT" --invalid 2>&1 || true)
echo "$ERR_OUT" | grep -q "Unknown option" && pass "unknown flag error" || fail "unknown flag"

# Test 10: Non-existent file warning
echo "Test 10: Non-existent file"
ERR_OUT=$(HOME="$TEST_HOME" "$SCRIPT" nonexistent.txt 2>&1 || true)
echo "$ERR_OUT" | grep -q "does not exist" && pass "nonexistent warning" || fail "nonexistent warning"

# Test 11: File with spaces
echo "Test 11: File with spaces"
echo "content" > "file with spaces.txt"
printf "y\n" | HOME="$TEST_HOME" "$SCRIPT" "file with spaces.txt"
[ ! -f "file with spaces.txt" ] && pass "spaces file deleted" || fail "spaces file not deleted"

# Test 12: Directory deletion
echo "Test 12: Dir deletion"
mkdir -p "testdir"
echo "nested" > "testdir/nested.txt"
printf "y\n" | HOME="$TEST_HOME" "$SCRIPT" "testdir"
[ ! -d "testdir" ] && pass "dir deleted" || fail "dir not deleted"

# Test 13: Clear preserves .trash dir
echo "Test 13: Clear preserves dir"
printf "y\n" | HOME="$TEST_HOME" "$SCRIPT" -c
[ -d "$TEST_HOME/.trash" ] && pass "trash dir preserved" || fail "trash dir deleted"

# Test 14: Empty trash message
echo "Test 14: Empty trash"
HOME="$TEST_HOME" "$SCRIPT" --list 2>&1 | grep -q "empty" && pass "empty trash message" || fail "empty trash msg"

# Test 15: Multiple files
echo "Test 15: Multiple files"
echo "a" > "m1.txt"
echo "b" > "m2.txt"
printf "y\n" | HOME="$TEST_HOME" "$SCRIPT" m1.txt m2.txt
[ ! -f "m1.txt" ] && [ ! -f "m2.txt" ] && pass "multi deleted" || fail "multi not all deleted"

# Test 16: Version help
echo "Test 16: --version exit 0"
HOME="$TEST_HOME" "$SCRIPT" --version > /dev/null 2>&1
[ $? -eq 0 ] && pass "version exits 0" || fail "version failed"

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
[ "$FAIL" -eq 0 ] && echo "ALL TESTS PASSED" || echo "SOME TESTS FAILED"
