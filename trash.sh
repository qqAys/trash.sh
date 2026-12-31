#!/bin/bash

# trash.sh — A safer rm alternative that moves files and directories
# to a trash bin instead of permanently deleting them.
# https://github.com/qqAys/trash.sh

set -euo pipefail

# === Configuration ===
TRASH_DIR="$HOME/.trash"
VERSION="1.1.1"

# === Helper Functions ===

# Print usage information
usage() {
    cat <<EOF
Usage: trash.sh [OPTION]... FILE...

Move FILE(s) to the trash bin (~/.trash) instead of deleting them permanently.
As a safe alternative to rm, files are renamed with timestamps and moved to trash.

Options:
  -c, --clear         Clear the entire trash (requires confirmation)
  -l, --list          List items in the trash
  -r, --restore NAME  Restore a file from trash (use --list to see names)
  -n, --dry-run       Preview actions without executing
  -h, --help          Show this help message
  -v, --version       Show version information

Examples:
  trash.sh file1 file2            Move files to trash
  trash.sh directory/             Move directory to trash
  trash.sh -c                     Clear the trash
  trash.sh -l                     List trash contents
  trash.sh -r file.txt-2024-01-01 Restore a file

Note: After using trash.sh, you can alias rm to trash.sh for safe deletion:
  alias rm="trash.sh"
EOF
}

# Print version
version() {
    echo "trash.sh v${VERSION}"
}

# Initialize the trash directory
init_trash() {
    if [ ! -d "$TRASH_DIR" ]; then
        mkdir -p "$TRASH_DIR"
        chmod 700 "$TRASH_DIR"
    fi
}

# Escape filename for safe display
escape_filename() {
    echo "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

# Count files and directories in trash
count_trash() {
    local file_count dir_count total_size
    file_count=$(find "$TRASH_DIR" -mindepth 1 -maxdepth 1 -type f 2>/dev/null | wc -l | tr -d ' ')
    dir_count=$(find "$TRASH_DIR" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')
    total_size=$(du -sh "$TRASH_DIR" 2>/dev/null | cut -f1 | tr -d ' ')
    echo "${file_count:-0} files, ${dir_count:-0} directories, ${total_size:-0} total"
}

# === Command Handlers ===

# Clear the trash
cmd_clear() {
    init_trash
    
    local count_info
    count_info=$(count_trash)
    
    echo "Trash contents:"
    echo "$count_info"
    echo ""
    find "$TRASH_DIR" -mindepth 1 2>/dev/null | head -20
    local remaining
    remaining=$(find "$TRASH_DIR" -mindepth 1 2>/dev/null | wc -l)
    if [ "$remaining" -gt 20 ]; then
        echo "  ... and $((remaining - 20)) more items"
    fi
    echo ""
    echo -n "Are you sure you want to permanently delete all items in the trash? [y/N]: "
    read -r CONFIRM
    if [ "$CONFIRM" = "y" ] || [ "$CONFIRM" = "Y" ]; then
        # Use /bin/rm carefully - only clear contents, not the directory itself
        if [ -d "$TRASH_DIR" ]; then
            find "$TRASH_DIR" -mindepth 1 -delete 2>/dev/null || true
        fi
        echo "Trash cleared."
    else
        echo "Operation cancelled."
    fi
}

# List items in trash
cmd_list() {
    init_trash
    
    local count_info
    count_info=$(count_trash)
    echo "Trash contents (${count_info}):"
    echo "---"
    
    local items
    items=$(find "$TRASH_DIR" -mindepth 1 2>/dev/null | sort)
    
    if [ -z "$items" ]; then
        echo "(trash is empty)"
    else
        echo "$items" | while IFS= read -r item; do
            local name size type_str
            name=$(basename "$item")
            if [ -d "$item" ]; then
                type_str="dir"
                size=$(du -sh "$item" 2>/dev/null | cut -f1 | tr -d ' ')
            else
                type_str="file"
                size=$(du -sh "$item" 2>/dev/null | cut -f1 | tr -d ' ')
            fi
            printf "  [%s] %s (%s)\n" "$type_str" "$name" "${size:-0}"
        done
    fi
}

# Restore a file from trash
cmd_restore() {
    local restore_name="$1"
    init_trash
    
    # Find matching file in trash (latest match by name)
    local found_item
    # Search at all depths for nested trash directories
    found_item=$(find "$TRASH_DIR" -name "${restore_name}-*" -type f -o \
                 -name "${restore_name}-*" -type d 2>/dev/null | sort | tail -1)
    
    if [ -z "$found_item" ]; then
        # Try without timestamp suffix
        found_item=$(find "$TRASH_DIR" -name "$restore_name" 2>/dev/null | sort | tail -1)
    fi
    
    if [ -z "$found_item" ]; then
        echo "Error: Cannot find '${restore_name}' in trash."
        echo "Use 'trash.sh --list' to see available items."
        return 1
    fi
    
    local basename_name
    basename_name=$(basename "$found_item")
    
    echo "Found in trash: $basename_name"
    echo -n "Restore to original location? [y/N]: "
    read -r CONFIRM
    if [ "$CONFIRM" = "y" ] || [ "$CONFIRM" = "Y" ]; then
        # Determine original location by stripping timestamp suffix
        local original_name
        original_name=$(echo "$basename_name" | sed 's/-[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}_[0-9]\{2\}-[0-9]\{2\}-[0-9]\{2\}$//')
        
        if [ -e "$original_name" ]; then
            echo "Warning: '${original_name}' already exists at the original location!"
            echo -n "Would you like to overwrite it? [y/N]: "
            read -r OVERWRITE
            if [ "$OVERWRITE" != "y" ] && [ "$OVERWRITE" != "Y" ]; then
                echo "Restore cancelled."
                return 0
            fi
        fi
        
        mv "$found_item" "$original_name"
        echo "Restored '${basename_name}' to '${original_name}'."
    else
        echo "Restore cancelled."
    fi
}

# Show help
cmd_help() {
    usage
}

# === Main Logic ===

# Show version
if [ "${1:-}" = "--version" ] || [ "${1:-}" = "-v" ]; then
    version
    exit 0
fi

# Show help
if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    usage
    exit 0
fi

# Initialize trash
init_trash

# Handle commands
case "${1:-}" in
    -c|--clear)
        cmd_clear
        exit 0
        ;;
    -l|--list)
        cmd_list
        exit 0
        ;;
    -r|--restore)
        if [ $# -lt 2 ]; then
            echo "Error: --restore requires a filename argument."
            echo "Use 'trash.sh --list' to see available items."
            exit 1
        fi
        cmd_restore "$2"
        exit 0
        ;;
    -n|--dry-run)
        # FIX: Set DRY_RUN flag before shifting
        DRY_RUN=true
        shift
        ;;
    -*)
        echo "Error: Unknown option '${1}'"
        echo "Use 'trash.sh --help' for usage information."
        exit 1
        ;;
esac

# === Delete Mode ===

# Check for arguments
if [ $# -eq 0 ]; then
    echo "Error: No files or directories specified."
    echo "Use 'trash.sh --help' for usage information."
    exit 1
fi

# Get dry-run flag
DRY_RUN="${DRY_RUN:-false}"
ITEMS_TO_TRASH=()

# Parse items (ignore --dry-run if still in args)
for arg in "$@"; do
    case "$arg" in
        --dry-run|-n)
            DRY_RUN=true
            ;;
        *)
            ITEMS_TO_TRASH+=("$arg")
            ;;
    esac
done

# Generate timestamp
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")

# Preview items to be trashed
for FILE in "${ITEMS_TO_TRASH[@]}"; do
    if [ -e "$FILE" ] || [ -L "$FILE" ]; then
        echo "Items to trash:"
        if [ -d "$FILE" ] && [ ! -L "$FILE" ]; then
            echo "  Directory: $(escape_filename "$FILE")"
        else
            echo "  File: $(escape_filename "$FILE")"
        fi
    else
        echo "Warning: '${FILE}' does not exist."
    fi
done

# Confirm operation
if [ "$DRY_RUN" = "false" ]; then
    echo -n "Are you sure? [Y/N]: "
    read -r CONFIRM_MOVE
    if [ "$CONFIRM_MOVE" != "Y" ] && [ "$CONFIRM_MOVE" != "y" ]; then
        echo "Operation cancelled."
        exit 0
    fi
fi

# Move items to trash
if [ "$DRY_RUN" = "true" ]; then
    echo "[DRY RUN] No files were actually deleted."
else
for FILE in "${ITEMS_TO_TRASH[@]}"; do
    if [ -e "$FILE" ] || [ -L "$FILE" ]; then
        BASENAME=$(basename "$FILE")
        DEST_NAME="${BASENAME}-${TIMESTAMP}"
        
        # Handle name collision by appending a counter
        if [ -e "$TRASH_DIR/$DEST_NAME" ]; then
            COUNTER=1
            while [ -e "$TRASH_DIR/${DEST_NAME}.${COUNTER}" ]; do
                ((COUNTER++))
            done
            DEST_NAME="${DEST_NAME}.${COUNTER}"
        fi
        
        # Attempt move
        if mv -- "$FILE" "$TRASH_DIR/$DEST_NAME" 2>/dev/null; then
            echo "Moved $(escape_filename "$FILE") → ${DEST_NAME}"
        else
            # Fallback: if mv fails (cross-filesystem), try cp + rm
            if cp -a -- "$FILE" "$TRASH_DIR/$DEST_NAME" 2>/dev/null && rm -f -- "$FILE" 2>/dev/null; then
                echo "Moved (copy+remove) $(escape_filename "$FILE") → ${DEST_NAME}"
            else
                echo "Error: Failed to move '${FILE}' to trash. It was not deleted."
                # Clean up partial copy if it exists
                rm -f "$TRASH_DIR/$DEST_NAME" 2>/dev/null || true
            fi
        fi
    else
        echo "Warning: '${FILE}' does not exist."
    fi
done
fi

echo "Done."
