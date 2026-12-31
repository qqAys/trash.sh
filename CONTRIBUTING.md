# Contributing to trash.sh

Thank you for your interest in contributing to trash.sh! This document provides guidelines and instructions for contributing.

## Code of Conduct

Please be respectful and constructive in all interactions.

## Getting Started

1. **Fork** the repository
2. **Clone** your fork locally
3. **Create a branch** for your changes: `git checkout -b feature/my-feature`
4. **Make changes** following the guidelines below
5. **Test** your changes: `bash tests.sh`
6. **Commit** with clear, descriptive messages
7. **Push** to your fork and open a Pull Request

## Project Principles

trash.sh follows these core principles:

- **Data safety first**: No change should risk data loss
- **Keep it simple**: Minimal code, minimal dependencies
- **Cross-platform compatibility**: Works on macOS and Linux with bash
- **Backward compatibility**: Respect existing users' workflows
- **Real user needs**: Features should solve actual problems

## Development Guidelines

### Code Style
- Use `set -euo pipefail` at the top of scripts
- Quote all variable expansions: `"$VAR"` not `$VAR`
- Use `function_name()` syntax for function definitions
- Add comments for non-obvious logic
- Keep functions focused and small

### Adding Features
- Open an issue first to discuss the feature
- Ensure the feature aligns with project principles
- Add tests for new functionality
- Update documentation (README, CHANGELOG)

### Bug Fixes
- Include steps to reproduce
- Add a test case that catches the bug
- Explain the root cause in the PR description

### Testing
- Run the full test suite before submitting: `bash tests.sh`
- If adding new features, add corresponding tests
- Test on both macOS and Linux if possible

## Commit Messages

Follow [Conventional Commits](https://www.conventionalcommits.org/):

- `fix:` - Bug fixes
- `feat:` - New features
- `docs:` - Documentation changes
- `test:` - Test improvements
- `chore:` - Maintenance tasks
- `refactor:` - Code refactoring without behavior change

Example: `fix: handle spaces in filenames during restore`

## Pull Requests

- Fill out the PR template
- Link related issues
- CI must pass before merging
- For small fixes, self-merging is acceptable
- For larger changes, request review

## Reporting Issues

Use the issue templates:
- [Bug Report](.github/ISSUE_TEMPLATE/bug_report.md)
- [Feature Request](.github/ISSUE_TEMPLATE/feature_request.md)

Include as much detail as possible, especially:
- OS and Bash version
- Steps to reproduce (for bugs)
- Expected vs actual behavior
# Trigger
