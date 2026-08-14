///|
test "calculates historical balances and account activity" {
  let journal = parse_journal(sample_journal()).unwrap()
  assert_eq(
    journal
    .balance_at("Assets:Cash", Date::parse("2026-01-15").unwrap())
    .unwrap().minor,
    112550L,
  )
  let ledger = journal
    .account_ledger(
      "Assets:Cash",
      Date::parse("2026-01-10").unwrap(),
      Date::parse("2026-01-31").unwrap(),
    )
    .unwrap()
  assert_eq(ledger.opening_balance.minor, 100000L)
  assert_eq(ledger.entries.length(), 2)
  assert_eq(ledger.entries[0].running_balance.minor, 112550L)
  assert_eq(ledger.closing_balance.minor, 110000L)
  assert_eq(ledger.movement().minor, 10000L)
}

///|
test "produces balanced multi-account trial balance" {
  let journal = parse_journal(sample_journal()).unwrap()
  let trial = journal.trial_balance(Date::parse("2026-01-31").unwrap()).unwrap()
  assert_true(trial.balanced)
  assert_eq(trial.totals[0].debits, 112550L)
  assert_eq(trial.totals[0].credits, 112550L)
  assert_true(
    trial.to_text(journal).contains("TOTAL USD debit=1125.50 credit=1125.50"),
  )
}

///|
test "reports income expenses and net income for a period" {
  let journal = parse_journal(sample_journal()).unwrap()
  let report = journal
    .period_report(
      Date::parse("2026-01-01").unwrap(),
      Date::parse("2026-01-31").unwrap(),
    )
    .unwrap()
  assert_eq(report.totals[0].income, 12550L)
  assert_eq(report.totals[0].expenses, 2550L)
  assert_eq(report.totals[0].net_income, 10000L)
  assert_true(report.to_text(journal).contains("net=100.00"))
}

///|
test "checks passing and failing balance assertions" {
  let journal = parse_journal(sample_journal()).unwrap()
  let report = journal.check_assertions().unwrap()
  assert_true(report.accepted())
  assert_eq(report.passed, 1)
  let changed = parse_journal(
    sample_journal().replace(
      old="assert 2026-01-31 Assets:Cash 1100.00 USD",
      new="assert 2026-01-31 Assets:Cash 1099.00 USD",
    ),
  ).unwrap()
  let failed = changed.check_assertions().unwrap()
  assert_false(failed.accepted())
  assert_eq(failed.results[0].difference.minor, 100L)
}

///|
test "filters transactions and summarizes journal usage" {
  let journal = parse_journal(sample_journal()).unwrap()
  assert_eq(journal.transactions_with_tag("revenue").length(), 1)
  assert_eq(journal.transactions_by_payee("sale").length(), 1)
  let stats = journal.stats()
  assert_eq(stats.transactions, 3)
  assert_eq(stats.postings, 6)
  assert_eq(stats.tags.length(), 2)
  assert_true(stats.to_text().contains("dates=2026-01-01..2026-01-20"))
}

///|
test "rejects invalid report queries" {
  let journal = parse_journal(sample_journal()).unwrap()
  let start = Date::parse("2026-02-01").unwrap()
  let end = Date::parse("2026-01-01").unwrap()
  assert_eq(
    journal.account_ledger("Assets:Cash", start, end).unwrap_err().code,
    "query.range.invalid",
  )
  assert_eq(
    journal.period_report(start, end).unwrap_err().code,
    "report.range.invalid",
  )
  assert_eq(
    journal.balance_at("Assets:Missing", end).unwrap_err().code,
    "query.account.undeclared",
  )
}

///|
test "guards aggregate amount overflow" {
  assert_eq(
    add_minor_checked(9000000000000000L, 1L, "test").unwrap_err().code,
    "amount.aggregate.range",
  )
  assert_eq(
    add_minor_checked(-9000000000000000L, -1L, "test").unwrap_err().code,
    "amount.aggregate.range",
  )
}
