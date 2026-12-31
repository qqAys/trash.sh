#!/bin/bash
# Improve escape_filename to handle backslashes and other special chars
# P3: Improve escape_filename (handle special chars)

FILE="trash.sh"

# Find line number of escape_filename function
LINE=$(grep -n '^escape_filename()' "$FILE" | cut -d: -f1)

if [ -z "$LINE" ]; then
    echo "ERROR: escape_filename function not found"
    exit 1
fi

# Replace the function body (next line after function declaration)
# Current: echo "$1" | sed 's/\"/\\\"/g'
# New: Handle backslashes first, then double quotes
sed -i '' "${LINE}s|.*|    echo \"\$1\" | sed 's/\\\\/\\\\\\\\/g; s/\"/\\\\\"/g'|g" "$FILE"

echo "Updated escape_filename() on line $LINE"
grep -A1 'escape_filename()' "$FILE" | head -3
