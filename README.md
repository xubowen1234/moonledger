# MoonLedger

MoonLedger is an original MoonBit library and CLI for deterministic double-entry
journal validation and financial ledger analysis. It parses a small text format,
uses exact fixed-point amounts, rejects invalid postings with stable diagnostics,
and produces account ledgers, trial balances, period results, financial-position
views, hierarchy rollups, assertion audits, and JSON reports.

The project is intentionally an accounting engine rather than a banking service.
It does not connect to banks, calculate tax or payroll, fetch exchange rates, or
provide financial advice.

## Why MoonLedger

Small tools often need auditable financial state without embedding a database or
accepting floating-point rounding. MoonLedger keeps the core loop explicit:

1. declare currencies and accounts;
2. record dated transactions with signed postings;
3. validate every transaction per currency;
4. query balances and reports from the validated journal;
5. verify expected balances with assertions.

Positive amounts are debits and negative amounts are credits. Every transaction
must sum to zero independently in every currency it uses.

## Status

Version `0.2.0` supports the MoonBit `wasm-gc`, `wasm`, JavaScript, and native
check targets. Portable tests run on `wasm-gc`, `wasm`, and JavaScript. Native
tests and CLI flows run in CI on Ubuntu, where a C compiler is available.

The implementation and tests contain approximately 4,000 effective MoonBit lines.

## Quick Start

Requirements:

- MoonBit toolchain `0.1.20260713` or newer;
- network access for the first `moon update`;
- a C compiler only for native builds and native tests.

Resolve the single CLI support dependency and run the built-in demonstration:

```bash
moon update
moon run cmd/main --target js -- demo
```

The demonstration executes real parsing, validation, trial-balance, period-report,
and assertion behavior. Its complete expected output is committed at
`examples/demo.expected.txt`; file validation output is committed at
`examples/shop.validate.expected.txt`.

## Journal Format

```text
currency USD 2

account Assets:Cash asset USD open=2026-01-01
account Equity:Opening equity USD
account Income:Sales income USD

tx open-001 2026-01-01 "Opening capital"
  post Assets:Cash 1000.00 USD
  post Equity:Opening -1000.00 USD
  tag opening
end

assert 2026-01-31 Assets:Cash 1000.00 USD
```

Declarations and transactions remain in source order. Transactions must be in
nondecreasing date order. Comments start with `#` outside quoted text. Currency
declarations must precede amounts that use them. See [FORMAT.md](docs/FORMAT.md)
for the complete grammar, limits, and diagnostics.

## CLI

The CLI reads a UTF-8 journal directly from disk with `--file PATH`. For embedded
or generated input, `--journal TEXT` remains available; encode newlines as `\n`,
tabs as `\t`, and backslashes as `\\`. The two input forms are mutually exclusive.

```text
moonledger validate   INPUT
moonledger normalize  INPUT
moonledger balance    INPUT --account NAME --date YYYY-MM-DD
moonledger ledger     INPUT --account NAME --start DATE --end DATE
moonledger trial      INPUT --date YYYY-MM-DD [--json]
moonledger period     INPUT --start DATE --end DATE [--json]
moonledger position   INPUT --date YYYY-MM-DD [--json]
moonledger hierarchy  INPUT --date YYYY-MM-DD
moonledger assertions INPUT [--json]
moonledger stats      INPUT [--json]
moonledger tag        INPUT --tag NAME
moonledger payee      INPUT --contains TEXT
moonledger demo

INPUT := --file PATH | --journal TEXT
```

Exit codes are stable:

- `0`: valid input and accepted report;
- `1`: an assertion or report invariant failed;
- `2`: invalid input, option, date, or query.

Direct file examples using the committed sample:

```bash
moon run cmd/main --target js -- validate --file examples/shop.ledger
moon run cmd/main --target js -- trial --file examples/shop.ledger --date 2026-01-31
moon run cmd/main --target js -- assertions --file examples/shop.ledger --json
```

PowerShell example for generated text input:

```powershell
$journal = (Get-Content -Raw examples/shop.ledger).Replace('\', '\\').Replace('"', '\"').Replace("`r`n", '\n').Replace("`n", '\n')
moon run cmd/main --target js -- trial --journal $journal --date 2026-01-31
```

Bash example:

```bash
journal=$(sed ':a;N;$!ba;s/\\/\\\\/g;s/\n/\\n/g' examples/shop.ledger)
moon run cmd/main --target js -- assertions --journal "$journal" --json
```

## Library API

The generated public interface is committed in `pkg.generated.mbti`. The main
entry points are:

```moonbit
let journal = parse_journal(source).unwrap()
let at_month_end = Date::parse("2026-01-31").unwrap()
let cash = journal.balance_at("Assets:Cash", at_month_end).unwrap()
let trial = journal.trial_balance(at_month_end).unwrap()
let period = journal.period_report(
  Date::parse("2026-01-01").unwrap(),
  at_month_end,
).unwrap()
let audit = journal.check_assertions().unwrap()
```

All successful `parse_journal` results have already passed declaration,
chronology, account lifecycle, currency, posting, and per-currency balance checks.
Query aggregation enforces the same portable `9,000,000,000,000,000` minor-unit
safety bound as parsing.

## Reports

- `balance_at` returns a debit-positive signed balance through a date.
- `account_ledger` returns opening balance, ordered entries, running balances, and
  closing balance for a closed range.
- `trial_balance` separates debit and credit balances and proves equality per
  currency.
- `period_report` presents income, expense, and net income per currency.
- `position_report` checks assets against liabilities, equity, and unclosed current
  earnings.
- `hierarchy_report` rolls declared accounts into colon-separated parent paths.
- `check_assertions` compares journal assertions with computed historical balances.
- `stats` and transaction filters support inspection and automation.

Reports do not convert currencies. Each currency is a separate balanced unit.

## Verification

```bash
moon fmt --check
moon check --target wasm-gc --deny-warn
moon check --target wasm --deny-warn
moon check --target js --deny-warn
moon check --target native --deny-warn
moon test --target wasm-gc
moon test --target wasm
moon test --target js
moon test --target native
moon run cmd/main --target js -- demo
moon run cmd/main --target native -- demo
```

Native test/build commands require `cc`, `gcc`, `clang`, or MSVC. CI reproduces
all commands on a clean Ubuntu runner and compares CLI output with committed files.

## Boundaries

Supported behavior and explicit non-goals are recorded in [SCOPE.md](docs/SCOPE.md).
Architecture and invariants are in [ARCHITECTURE.md](docs/ARCHITECTURE.md). This is
not a port, and its comparison with reserved hackathon projects is documented in
[IDEATION.md](docs/IDEATION.md).

## License and Attribution

MoonLedger is licensed under Apache License 2.0. Dependency and source attribution
is in [THIRD_PARTY.md](THIRD_PARTY.md). AI assistance is disclosed in
[AI_USAGE.md](AI_USAGE.md). No borrowed code, financial datasets, or visual assets
are included.
