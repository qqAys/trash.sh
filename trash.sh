#!/bin/bash
# Move files to a private, recoverable store. Compatible with Bash 3.2.
set -euo pipefail
umask 077
export LC_COLLATE=C
unset CDPATH
VERSION="1.2.0"

usage() {
    cat <<'EOF'
Usage: trash.sh [--dry-run] [--] FILE...
  -l, --list          Show IDs, sizes and original paths
  -r, --restore NAME  Restore the latest exact basename to its original path
      --restore-id ID Restore a specific entry shown by --list
  -c, --clear         Permanently delete listed script entries after confirmation
  -n, --dry-run       Preview moves without writing anything
  -h, --help          Show help
  -v, --version       Show version
Use a dedicated command, e.g. trash.sh -- -file. This is not rm syntax.
Older ~/.trash entries and Finder's Trash are left alone.
EOF
}

die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
exists() { [[ -e "$1" || -L "$1" ]]; }
confirm() {
    local answer
    printf '%s [y/N]: ' "$1"
    IFS= read -r answer || die "Confirmation required."
    if [[ "$answer" != y && "$answer" != Y ]]; then
        echo "Operation cancelled."
        exit 0
    fi
}

case "${1:-}" in
    -v|--version) echo "trash.sh v$VERSION"; exit 0 ;;
    -h|--help) usage; exit 0 ;;
esac

[[ ${HOME:-} == /* && -d "$HOME" ]] || die "HOME must be an absolute directory."
# Resolve parents physically, never follow the final component of a source.
physical_dir() {
    (cd -P -- "$1" && printf '%s.' "$PWD")
}
home_path=$(physical_dir "$HOME") || die "Cannot resolve HOME."
store="${home_path%.}/.trash-sh"
if exists "$store"; then
    [[ -d "$store" && ! -L "$store" && -O "$store" && -r "$store" && -x "$store" ]] ||
        die "Unsafe or inaccessible trash directory."
fi

# Each atomic directory reservation owns one payload, even for dangling links.
# NUL termination preserves whitespace, glob characters and trailing newlines.
read_entry() {
    local dir=$1
    [[ ! -L "$store" && ${dir##*/} =~ ^[0-9]{8}T[0-9]{6}Z-[0-9]{6}-[A-Za-z0-9]{8}$ &&
       -d "$dir" && ! -L "$dir" && -O "$dir" &&
       -f "$dir/origin" && ! -L "$dir/origin" ]] &&
        exists "$dir/item" &&
        IFS= read -r -d '' original < "$dir/origin" &&
        [[ "$original" == /* && "$original" != */ && "$original" != */. && "$original" != */.. ]]
}

list_or_clear() {
    local mode=$1 dir size failed=0 count=0
    local entries=()
    for dir in "$store"/*; do
        exists "$dir" || continue
        if ! read_entry "$dir"; then
            printf 'Unrecognized entry left untouched: %q\n' "$dir" >&2
            failed=1
            continue
        fi
        entries+=("$dir")
        count=$((count + 1))
        size=$(du -sh "$dir/item" | cut -f1) || die "Cannot inspect entry."
        printf '%s  %s  %q\n' "${dir##*/}" "$size" "$original"
    done
    if ((count == 0 && failed == 0)); then echo "(trash is empty)"; fi
    ((failed == 0)) || return 1
    if [[ "$mode" == clear && "$count" -gt 0 ]]; then
        confirm "Permanently delete these $count entries?"
        for dir in "${entries[@]}"; do
            if ! read_entry "$dir" || ! /bin/rm -rf -- "$dir/item" ||
               ! /bin/rm -- "$dir/origin" || ! rmdir "$dir"; then
                printf 'Failed to clear %q\n' "$dir" >&2
                failed=1
            fi
        done
        ((failed == 0)) || return 1
        echo "Trash cleared."
    fi
}

restore() {
    local mode=$1 name=$2 dir match='' target='' nested='' path parent
    [[ -n "$name" && "$name" != */* && "$name" != . && "$name" != .. ]] ||
        die "Specify one basename or entry ID."
    # UTC timestamps and zero-padded counters sort chronologically in C locale.
    for dir in "$store"/*; do
        read_entry "$dir" || continue
        if [[ ( "$mode" == id && ${dir##*/} == "$name" ) ||
              ( "$mode" == name && ${original##*/} == "$name" ) ]]; then
            match=$dir
            target=$original
        fi
    done
    if [[ -n "$match" ]]; then
        path="$match/item"
    elif [[ "$mode" == name ]]; then
        # Only a unique, literal nested match may be extracted to the cwd.
        for dir in "$store"/*; do
            read_entry "$dir" || continue
            [[ -d "$dir/item" && ! -L "$dir/item" ]] || continue
            while IFS= read -r -d '' path; do
                [[ ${path##*/} == "$name" ]] || continue
                [[ -z "$nested" ]] || die "Ambiguous nested name. Restore the parent by ID."
                nested=$path
            done < <(find "$dir/item" -mindepth 1 -print0)
        done
        [[ -n "$nested" ]] || die "Cannot find item in trash."
        path=$nested
        target="$PWD/$name"
        printf 'Nested item: %q\n' "$path"
    else
        die "Cannot find ID in trash."
    fi
    parent=${target%/*}
    parent=${parent:-/}
    [[ -d "$parent" ]] || die "Original parent is missing. Recreate it before restoring."
    if [[ -n "$match" ]]; then
        local resolved
        resolved=$(physical_dir "$parent") || die "Cannot open original directory."
        [[ ${resolved%.} == "$parent" ]] || die "Original directory now resolves elsewhere."
    fi
    printf 'Restore to %q\n' "$target"
    exists "$target" && die "Destination already exists. Move it aside first."
    confirm "Restore this item?"
    exists "$target" && die "Destination appeared during confirmation."
    mv -n -- "$path" "$target" || die "Restore failed."
    if exists "$path" || ! exists "$target"; then die "Restore incomplete."; fi
    if [[ -n "$match" ]]; then
        /bin/rm -- "$match/origin"
        rmdir "$match"
    fi
    printf 'Restored %q\n' "$target"
}

case "${1:-}" in
    -c|--clear|-l|--list)
        [[ $# == 1 ]] || die "List and clear do not take additional arguments."
        case "$1" in
            -c|--clear) list_or_clear clear ;;
            *) list_or_clear list ;;
        esac
        exit 0 ;;
    -r|--restore|--restore-id)
        [[ $# == 2 ]] || die "Restore requires exactly one basename or ID."
        if [[ "$1" == --restore-id ]]; then restore id "$2"; else restore name "$2"; fi
        exit 0 ;;
esac

dry_run=false
options=true
sources=()
failed=0
for arg in "$@"; do
    if [[ "$options" == true ]]; then
        case "$arg" in
            --) options=false; continue ;;
            -n|--dry-run) dry_run=true; continue ;;
            -*) die "Unknown option '$arg'. Use -- before filenames starting with '-'." ;;
        esac
    fi
    while [[ "$arg" == */ && "$arg" != / ]]; do arg=${arg%/}; done
    name=${arg##*/}
    [[ -n "$name" && "$name" != . && "$name" != .. ]] || die "Invalid path."
    if ! exists "$arg"; then
        printf 'Error: %q does not exist.\n' "$arg" >&2
        failed=1
        continue
    fi
    case "$arg" in
        */*) parent=${arg%/*}; parent=${parent:-/} ;;
        *) parent=. ;;
    esac
    resolved=$(physical_dir "$parent") || die "Cannot resolve parent."
    parent=${resolved%.}
    source_path="${parent%/}/$name"
    # Compare directory identities too, including on case-insensitive volumes.
    ancestor=$parent
    while [[ "$ancestor" != / ]]; do
        [[ ! "$ancestor" -ef "$store" ]] || die "Cannot trash stored items."
        ancestor=${ancestor%/*}
        ancestor=${ancestor:-/}
    done
    if [[ "$source_path" == "$store" || "$source_path" == "$store/"* ||
          "$store" == "$source_path/"* || "$source_path" -ef "$store" ]]; then
        die "Cannot trash the store, its contents or its ancestors."
    fi
    sources+=("$source_path")
    printf 'Move %q\n' "$arg"
done
((failed == 0)) || exit 1
[[ ${sources[0]+present} ]] || die "No files or directories specified."
if [[ "$dry_run" == true ]]; then echo "[DRY RUN] No files moved."; exit 0; fi
confirm "Move the listed items to trash?"
if ! exists "$store"; then mkdir -m 700 "$store" || [[ -d "$store" ]]; fi
[[ -d "$store" && ! -L "$store" && -O "$store" ]] || die "Unsafe trash directory."

stamp=$(date -u +%Y%m%dT%H%M%SZ)
counter=0
# Do not reuse a gap below a newer same-second entry after an ID restore.
for previous in "$store/$stamp"-??????-????????; do
    suffix=${previous%-*}
    suffix=${suffix##*-}
    if [[ $suffix =~ ^[0-9]{6}$ ]]; then counter=$((10#$suffix + 1)); fi
done
for source_path in "${sources[@]}"; do
    # A second process could restore an item while a clear prompt is open.
    # Never give its stale confirmation the ID of a newly trashed item.
    ((counter < 1000000)) || die "No free entry IDs."
    printf -v prefix '%s/%s-%06d' "$store" "$stamp" "$counter"
    counter=$((counter + 1))
    entry=$(mktemp -d "$prefix-XXXXXXXX") || die "Cannot reserve trash entry."
    printf '%s\0' "$source_path" > "$entry/origin"
    if mv -- "$source_path" "$entry/item"; then
        printf 'Moved %q [%s]\n' "$source_path" "${entry##*/}"
    else
        # Retain partial copies for inspection. Never delete the source on error.
        if ! exists "$entry/item"; then
            /bin/rm -- "$entry/origin"
            rmdir "$entry"
        fi
        printf 'Move failed for %q\n' "$source_path" >&2
        failed=1
    fi
done
exit "$failed"
