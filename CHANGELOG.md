# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]
## [1.2.0] - 2027-01-01

### Added
- `--list` / `-l`: List all items in the trash with sizes
- `--restore NAME` / `-r`: Restore a file from trash by base filename
- `--dry-run` / `-n`: Preview deletion without executing
- `--version` / `-v`: Show version information
- `--help` / `-h`: Show full usage information
- Name collision handling (auto-assigns `.1`, `.2` suffixes)
- Cross-filesystem fallback (`cp -a` + `rm` when `mv` fails)
- Symlink support

### Fixed
- Fixed --dry-run flag not preventing deletion when used as a positional argument
- Fixed count_trash nested file double-counting issue
- Fixed string comparison edge cases
- README alias typo fixed in both EN/CN docs (`/~/trash.sh` → `~/trash.sh`)
- tests.sh version check updated to match actual version (1.1.1)

### Improved
- `escape_filename()`: Now handles backslashes in addition to double quotes
- `cmd_restore()`: Search nested trash directories for restoration
- Safer trash clearing with `find -mindepth 1 -delete` (preserves `~/.trash` directory)

### Changed
- Improved output formatting (trimmed whitespace from `du`/`wc` output)
- Added `set -euo pipefail` for strict error handling
- Updated README with full command reference and usage examples

### CI/CD
- GitHub Actions workflow for automated testing on push/PR (ShellCheck + macOS/Linux)
- Comprehensive test suite expanded to 16 tests
- GitHub issue templates (bug report, feature request)
- GitHub PR template
- CONTRIBUTING.md with development guidelines and style guide
>>>>>>> 52df68b (chore: prepare v1.2.0 release)

## [1.1.1] - 2026-12-31

### Fixed
- Fixed README alias typo (`/~/trash.sh` → `~/trash.sh`) in both English and Chinese docs
- Updated tests.sh version check to match actual version (1.1.0 → 1.1.1)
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

## [1.1.0] - 2026-12-31

### Added
- Core script rewrite with full argument parsing
- `rm -c` to clear trash with confirmation
- Timestamp-based file renaming
- README documentation (EN/CN)
- MIT License

[Unreleased]: https://github.com/qqAys/trash.sh/compare/v1.1.1...HEAD
[1.1.1]: https://github.com/qqAys/trash.sh/releases/tag/v1.1.1
[1.1.0]: https://github.com/qqAys/trash.sh/releases/tag/v1.1.0
