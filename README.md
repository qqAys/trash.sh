[简体中文](./README.zh-CN.md)

# trash.sh

Move files, directories and symbolic links into a private trash directory and restore them later. Runs on macOS and Linux with Bash 3.2 or newer and standard system utilities.

**Upgrading from 1.2.0 or earlier?** New entries use `~/.trash-sh`. On case-insensitive macOS volumes, the old `~/.trash` may be Finder’s `~/.Trash`. The new script leaves it alone. Recover older items manually or through Finder before considering cleanup. Never run an old copy’s clear command on that shared directory.

## Install v1.2.1

Download the [release](https://github.com/qqAys/trash.sh/releases/tag/v1.2.1) script or use the tagged source. The following commands install a dedicated `trash` command. Check for an existing command or alias before installing.

```bash
mkdir -p "$HOME/.local/bin"
curl -fL https://raw.githubusercontent.com/qqAys/trash.sh/v1.2.1/trash.sh -o "$HOME/.local/bin/trash.sh" &&
  chmod +x "$HOME/.local/bin/trash.sh"
alias trash='"$HOME/.local/bin/trash.sh"'
trash --version
```

To keep the alias, add the alias line to `~/.bashrc` or `~/.zshrc`. Remove any old `rm` alias pointing to this script. **Keep `rm` separate.** Here `-r` restores an item and `-c` permanently clears entries. The script does not implement `rm -rf`.

## Move and recover

```bash
trash --dry-run "notes from Monday.txt" project/
trash "notes from Monday.txt" project/
trash -- -filename
trash --list
trash --restore "notes from Monday.txt"
trash --restore-id 20270102T083015Z-000001-R7pk9wZ2
```

- Preview with `-n` or `--dry-run` without creating a directory. Confirm a move with `y`. Use `--` before a filename that starts with a dash.
- `-l` or `--list` shows each ID, disk usage and original path. Replace the example ID with one from your list. Each entry keeps its payload in `item` and the NUL-terminated original path in `origin`.
- `-r NAME` or `--restore NAME` restores the newest exact basename to its original directory. For duplicates, use `--restore-id ID`. Recreate missing parents or move conflicting destinations aside first. Existing files, directories and links are never intentionally overwritten.
- When no top-level name matches, a single matching descendant can be extracted to the current directory after confirmation. Ambiguous matches are refused. To recover the whole directory, restore its ID.
- `-c` or `--clear` permanently removes the listed entries after confirmation. Unknown entries can block cleanup. Inspect the directory and back up important data before making manual changes.
- Use `--help` for options. Check nonzero exits and re-list after a partial failure. Keep backups, especially for moves between filesystems.

## Contributing

See [CONTRIBUTING.md](./CONTRIBUTING.md) for tests and review, [CHANGELOG.md](./CHANGELOG.md) for release history and [LICENSE](./LICENSE) for the MIT license.
