# Changelog

All notable changes are documented here. The project follows Semantic Versioning.

## [Unreleased]

- No unreleased changes.

## [0.2.0] - 2026-08-25

### Added

- Direct UTF-8 journal file input through `--file PATH` on the CLI.
- Stable diagnostics for conflicting, duplicate, missing, and unreadable file
  input options.
- Cross-target command tests and CI acceptance flows for file input.
- Compatibility with the current MoonBit `StringBuilder` constructor API.

## [0.1.0] - 2026-08-14

### Added

- Strict line-oriented currency, account, transaction, posting, tag, and balance
  assertion format.
- Exact fixed-point amount parsing with portable aggregate overflow protection.
- Per-currency double-entry validation, lifecycle checks, chronological ordering,
  canonical rendering, and stable diagnostics.
- Historical balance queries, account ledgers, trial balance, period result,
  financial position, hierarchy rollup, transaction filters, and journal stats.
- Text and JSON reports plus a portable CLI with stable exit codes.
- Twenty-six focused tests, runnable positive and negative examples, generated
  interfaces, multi-target CI, and project documentation.
