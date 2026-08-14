///|
fn sample_journal() -> String {
  (
    #|# MoonLedger sample
    #|currency USD 2
    #|
    #|account Assets:Cash asset USD open=2026-01-01
    #|account Equity:Opening equity USD
    #|account Income:Sales income USD
    #|account Expenses:Hosting expense USD
    #|
    #|tx open-001 2026-01-01 "Opening capital"
    #|  post Assets:Cash 1000 USD "bank deposit"
    #|  post Equity:Opening -1000.00 USD
    #|  tag opening
    #|end
    #|
    #|tx sale-001 2026-01-12 "First sale"
    #|  post Assets:Cash 125.50 USD
    #|  post Income:Sales -125.50 USD
    #|  tag revenue
    #|end
    #|
    #|tx host-001 2026-01-20 "Hosting"
    #|  post Expenses:Hosting 25.50 USD
    #|  post Assets:Cash -25.50 USD
    #|end
    #|
    #|assert 2026-01-31 Assets:Cash 1100.00 USD
  )
}

///|
test "parses a balanced journal and canonicalizes deterministically" {
  let journal = parse_journal(sample_journal()).unwrap()
  assert_eq(journal.currencies.length(), 1)
  assert_eq(journal.accounts.length(), 4)
  assert_eq(journal.transactions.length(), 3)
  assert_eq(journal.assertions.length(), 1)
  let canonical = journal.canonical()
  assert_eq(parse_journal(canonical).unwrap().canonical(), canonical)
  assert_true(canonical.contains("post Assets:Cash 1000.00 USD"))
}

///|
test "rejects undeclared accounts and unbalanced transactions" {
  let undeclared = sample_journal().replace(
    old="Income:Sales -125.50",
    new="Income:Missing -125.50",
  )
  assert_eq(
    parse_journal(undeclared).unwrap_err().code,
    "posting.account.undeclared",
  )
  let unbalanced = sample_journal().replace(
    old="Income:Sales -125.50",
    new="Income:Sales -120.00",
  )
  assert_eq(
    parse_journal(unbalanced).unwrap_err().code,
    "transaction.unbalanced",
  )
}

///|
test "rejects duplicate declarations and transaction identifiers" {
  let duplicate_currency = "currency USD 2\ncurrency USD 2\naccount Assets:A asset USD\n"
  assert_eq(
    parse_journal(duplicate_currency).unwrap_err().code,
    "currency.duplicate",
  )
  let duplicate_tx = sample_journal().replace(
    old="tx sale-001",
    new="tx open-001",
  )
  assert_eq(
    parse_journal(duplicate_tx).unwrap_err().code,
    "transaction.id.duplicate",
  )
}

///|
test "enforces chronological ordering and account lifecycle" {
  let out_of_order = sample_journal().replace(
    old="2026-01-20 \"Hosting\"",
    new="2025-12-20 \"Hosting\"",
  )
  assert_eq(parse_journal(out_of_order).unwrap_err().code, "transaction.order")
  let inactive = sample_journal().replace(
    old="open=2026-01-01",
    new="open=2026-02-01",
  )
  assert_eq(
    parse_journal(inactive).unwrap_err().code,
    "posting.account.inactive",
  )
}

///|
test "rejects malformed blocks comments and options" {
  assert_eq(
    parse_journal(sample_journal().replace(old="end\n\nassert", new="\nassert")).unwrap_err().code,
    "transaction.body.unknown",
  )
  assert_eq(
    parse_journal(
      sample_journal().replace(old="open=2026-01-01", new="since=2026-01-01"),
    ).unwrap_err().code,
    "account.option.unknown",
  )
  let embedded_comment = sample_journal().replace(
    old="\"First sale\"",
    new="\"First # sale\" # comment",
  )
  assert_eq(
    parse_journal(embedded_comment).unwrap().transactions[1].payee,
    "First # sale",
  )
}

///|
test "supports independently balanced currencies" {
  let source =
    #|currency USD 2
    #|currency JPY 0
    #|account Assets:USD asset USD
    #|account Equity:USD equity USD
    #|account Assets:JPY asset JPY
    #|account Equity:JPY equity JPY
    #|tx fx-transfer 2026-01-01 "Recorded external exchange"
    #|  post Assets:USD -10.00 USD
    #|  post Equity:USD 10.00 USD
    #|  post Assets:JPY 1500 JPY
    #|  post Equity:JPY -1500 JPY
    #|end
  assert_eq(parse_journal(source).unwrap().transactions.length(), 1)
}
