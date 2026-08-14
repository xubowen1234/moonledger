# MoonLedger 0.1 Journal Format

## Lexical Rules

- Input is UTF-8 text bounded to 8,388,608 characters and 100,000 lines.
- CRLF, CR, and LF are normalized as line separators.
- Empty lines are ignored.
- `#` begins a comment unless it appears inside quoted text.
- Keywords and account kinds are lowercase and case-sensitive.
- Identifiers contain ASCII letters, digits, `:`, `-`, `_`, or `.` and are at most
  96 characters.
- Quoted text supports `\"`, `\\`, `\n`, `\r`, and `\t` escapes.

## Grammar

```text
journal       := statement*
statement     := currency | account | transaction | assertion
currency      := "currency" CODE PRECISION
account       := "account" NAME KIND CODE account-option*
account-option:= "open=" DATE | "close=" DATE
transaction   := "tx" ID DATE QUOTED-TEXT transaction-line+ "end"
transaction-line := posting | tag
posting       := "post" NAME AMOUNT CODE QUOTED-TEXT?
tag           := "tag" IDENTIFIER
assertion     := "assert" DATE NAME AMOUNT CODE
KIND          := "asset" | "liability" | "equity" | "income" | "expense"
DATE          := YYYY-MM-DD
```

Whitespace between fields is one or more ASCII spaces after normalization.
Canonical output uses one space and two-space indentation within transactions.

## Exact Amounts

A currency precision is an integer from 0 through 6. An amount is a signed decimal
with no exponent or grouping separator. Fewer fractional digits are padded; more
fractional digits are rejected. Values are stored as `Int64` minor units, never as
floating point.

The magnitude of any parsed or aggregated amount is limited to
`9,000,000,000,000,000` minor units. This conservative bound makes behavior stable
on every supported target and catches overflow before arithmetic wraps.

## Accounting Rules

- Every account references one declared currency.
- A posting references a declared account and uses exactly that account's currency.
- A transaction contains at least two non-zero postings.
- Postings sum to zero independently for each currency in a transaction.
- Transactions use unique identifiers and nondecreasing dates.
- Posting dates respect optional account open/close bounds, both inclusive.
- Tags within one transaction are unique.
- Assertions reference declared accounts in the account currency.

Positive postings are debits. Negative postings are credits. Assets and expenses
normally carry debit balances; liabilities, equity, and income normally carry
credit balances. MoonLedger does not infer or synthesize a balancing posting.

## Stable Diagnostics

Diagnostics use this textual form:

```text
CODE at LOCATION: MESSAGE (expected EXPECTED, got ACTUAL)
```

Programs should use the `Diagnostic.code` field for decisions and treat the prose
as explanatory. Representative codes include `transaction.unbalanced`,
`posting.account.undeclared`, `posting.currency.mismatch`,
`posting.account.inactive`, `transaction.order`, `amount.precision`, and
`amount.aggregate.range`.

## Multiple Currencies

Transactions may contain several currencies only when each currency's postings
balance to zero independently. There is no exchange-rate model, valuation date, or
automatic gain/loss posting. A user records both sides of an external exchange as
explicit balanced postings.

