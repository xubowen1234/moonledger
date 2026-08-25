# Scope and Acceptance

## Supported

- A strict, documented line-oriented chart and journal format.
- Exact signed fixed-point amounts with configurable currency precision.
- Account declarations with asset, liability, equity, income, and expense kinds.
- Dated transactions containing two or more postings.
- Per-currency double-entry balancing and account currency enforcement.
- Deterministic normalization, balance queries, account activity, trial balance,
  income/expense period summaries, and balance assertions.
- Stable diagnostics with source line and machine-readable codes.
- Library APIs and a CLI runnable on portable MoonBit targets.
- UTF-8 journal file input with deterministic diagnostics, plus escaped inline
  journal input for embedding and automation.

## Partial

- Multiple currencies are supported as independent balanced units. MoonLedger does
  not perform foreign-exchange conversion or valuation.
- Reporting uses Gregorian ISO dates for ordering and range filtering, without
  calendar recurrence or timezone behavior.

## Unsupported

- Tax advice, payroll calculation, bank connectivity, live market prices, and
  jurisdiction-specific accounting rules.
- Floating-point amounts, implicit balancing entries, inventory costing, lots,
  and automated foreign-exchange gains or losses.
- Concurrent mutation or persistent database storage.

## Acceptance Flows

1. Parse a chart and multi-transaction journal, normalize it, and reproduce stable
   output.
2. Reject malformed dates and amounts, undeclared accounts, currency mismatches,
   duplicate transaction identifiers, and unbalanced postings with stable codes.
3. Query historical account balances and ordered activity.
4. Generate a trial balance whose debit and credit totals agree per currency.
5. Generate a bounded income/expense report and verify explicit balance assertions.
6. Read a committed journal file and run positive and negative CLI examples on
   JavaScript and native targets.

## License and Inputs

The project uses Apache License 2.0. The implementation, documentation, and sample
data are original. Runtime dependencies are limited to the MoonBit standard/core
libraries; any development-only dependency will be recorded in `THIRD_PARTY.md`.
