# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.2.1] - 2027-01-02

### Changed
- New items go to a private `~/.trash-sh` store. Existing `~/.trash` files and Finder's Trash are left untouched.
- List original paths and IDs. Use `--restore-id ID` to select a specific version.
- Refuse to overwrite existing paths, including dangling symbolic links.

### Fixed
- Keep pending clear confirmations from matching newer entries created in the same second.
- Record original paths and reserve a separate directory for each item, including same-name links.
- Match literal basenames before considering unique nested matches. Preserve whitespace and unusual filenames.
- Keep dry runs read-only, require confirmation independently of the environment and propagate failures.
- Restore the expanded tests from PR #10 and require a nonzero exit on any failing test.
- Use the packaged ShellCheck executable in CI and check both shell scripts.
- Check the expected version, including the tag version in tagged CI runs.

### Tests
- Restore the 16 previously merged tests and add regression coverage for positional dry-run, restoration, nested restoration, and filename escaping plus 16 isolated safety cases (36 tests total).
- Verify that a deliberately mismatched version makes the test runner fail on both CI platforms.

### Documentation
- Recommend a dedicated command and pinned download in both languages. Document old trash recovery.
- Restore the fuller contributor guide and issue/PR templates from PR #7.

## [1.2.0] - 2027-01-01

Tagged candidate only. No formal release.

### Changed
- Bump script version to 1.2.0.
- Add repository contribution files and configure a macOS/Linux CI matrix.

### Known issues
- The tagged commit omitted previously merged changes from PR #9 and PR #10; its test suite contained four tests rather than 16.
- The version expectation was stale, the test runner could report a successful exit despite failures, and the ShellCheck action could not be resolved.

## [1.1.1] - 2026-12-31

### Fixed
- Fixed --dry-run flag not preventing deletion when used as a positional argument
- Fixed count_trash nested file double-counting issue
- Fixed string comparison edge cases

### Added
- `--list` / `-l`: List all items in the trash with sizes
- `--restore NAME` / `-r`: Restore a file from trash by base filename
- `--dry-run` / `-n`: Preview deletion without executing
- `--version` / `-v`: Show version information
- `--help` / `-h`: Show full usage information
- Name collision handling (auto-assigns `.1`, `.2` suffixes)
- Cross-filesystem fallback (`cp -a` + `rm` when `mv` fails)
- Symlink support

### Changed
- Improved output formatting (trimmed whitespace from `du`/`wc` output)
- Safer trash clearing with `find -mindepth 1 -delete` (preserves `~/.trash` directory)
- Added `set -euo pipefail` for strict error handling
- Updated README with full command reference and usage examples

## Earlier development

### Added
- Core script rewrite with full argument parsing
- `rm -c` to clear trash with confirmation
- Timestamp-based file renaming
- README documentation (EN/CN)
- MIT License

[Unreleased]: https://github.com/qqAys/trash.sh/compare/v1.2.1...HEAD
[1.2.1]: https://github.com/qqAys/trash.sh/releases/tag/v1.2.1
[1.2.0]: https://github.com/qqAys/trash.sh/tree/v1.2.0
[1.1.1]: https://github.com/qqAys/trash.sh/releases/tag/v1.1.1
