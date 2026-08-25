# Architecture

MoonLedger is a pure deterministic core with a thin command adapter.

```text
UTF-8 file or escaped command text
  -> process-level input adapter
  -> journal text
  -> lexical line parser
  -> typed currency/account/transaction model
  -> static invariant validation
  -> immutable validated Journal
  -> balance aggregation
  -> ledgers, financial reports, assertions, JSON/text rendering
  -> portable CLI result (output plus exit code)
```

## Modules

- `diagnostic.mbt`, `text.mbt`, `date.mbt`, and `amount.mbt` define portable
  primitives and stable failures.
- `model.mbt` defines currencies, accounts, postings, transactions, assertions, and
  the journal.
- `parser.mbt`, `validation.mbt`, and `normalize.mbt` own the input boundary.
- `ledger.mbt` computes historical balances and ordered account activity.
- `trial_balance.mbt`, `period.mbt`, `position.mbt`, and `hierarchy.mbt` implement
  financial views without mutating the journal.
- `assertion.mbt` evaluates reconciliation assertions.
- `stats.mbt`, `json.mbt`, and `command.mbt` expose inspection and integration
  formats.
- `cmd/main` is the only process-level adapter. It reads UTF-8 files, converts
  their contents losslessly into the core command representation, and maps I/O
  failures to stable CLI diagnostics.

## Invariants

`parse_journal` returns `Ok` only after `validate_journal` succeeds. Downstream
functions can therefore rely on unique declarations, exact account currencies,
valid lifecycles, chronological transactions, and per-currency double-entry
balance. Public constructors still validate direct library-created values.

Aggregations remain fallible because a valid bounded posting set can exceed the
aggregate safety limit. Reports propagate `amount.aggregate.range` instead of
allowing target-specific overflow.

## Determinism

No report reads the clock, environment, filesystem, locale, network, or random
state. Only the executable adapter reads a user-selected journal file. Journal
order is preserved. Currency and account order follows declarations; transaction
and posting order follows source. JSON keys and text spacing are fixed.

## Complexity

The reference implementation favors predictable bounded scans over a target-
specific hash table dependency. Account lookup and some reports are linear or
quadratic in declared accounts and transactions. Safety limits cap currencies at
64, accounts at 4,096, transactions at 50,000, and postings per transaction at
256. These bounds fit the intended offline and embedded-tool workflows.

## Trust Boundary

Journal input and file paths are untrusted. The executable reports file failures
without exposing platform-specific internals. Parsing enforces size, syntax,
numeric, and structural limits before report generation. The library performs no
I/O, executes no embedded content, and does not treat payees, notes, or tags as
commands.
