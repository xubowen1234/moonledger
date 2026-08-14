///|
test "rolls account balances into implicit hierarchy parents" {
  let journal = parse_journal(sample_journal()).unwrap()
  let report = journal
    .hierarchy_report(Date::parse("2026-01-31").unwrap())
    .unwrap()
  let assets = report.rows.filter(fn(row) {
    row.path == "Assets" && row.currency == "USD"
  })
  assert_eq(assets.length(), 1)
  assert_eq(assets[0].rolled_balance, 110000L)
  assert_false(assets[0].declared)
  let cash = report.rows.filter(fn(row) { row.path == "Assets:Cash" })
  assert_eq(cash[0].direct_balance, 110000L)
  assert_true(cash[0].declared)
}

///|
test "financial position includes unclosed current earnings" {
  let journal = parse_journal(sample_journal()).unwrap()
  let report = journal
    .position_report(Date::parse("2026-01-31").unwrap())
    .unwrap()
  assert_true(report.balanced)
  let usd = report.totals[0]
  assert_eq(usd.assets, 110000L)
  assert_eq(usd.liabilities, 0L)
  assert_eq(usd.equity, 100000L)
  assert_eq(usd.income, 12550L)
  assert_eq(usd.expenses, 2550L)
  assert_eq(usd.current_earnings, 10000L)
  assert_eq(usd.right_side, 110000L)
  assert_eq(usd.difference, 0L)
}

///|
test "hierarchy separates identical paths by currency" {
  let source =
    #|currency USD 2
    #|currency JPY 0
    #|account Assets:Cash:USD asset USD
    #|account Equity:Open:USD equity USD
    #|account Assets:Cash:JPY asset JPY
    #|account Equity:Open:JPY equity JPY
    #|tx opening 2026-01-01 "Opening"
    #|  post Assets:Cash:USD 10.00 USD
    #|  post Equity:Open:USD -10.00 USD
    #|  post Assets:Cash:JPY 1500 JPY
    #|  post Equity:Open:JPY -1500 JPY
    #|end
  let journal = parse_journal(source).unwrap()
  let report = journal
    .hierarchy_report(Date::parse("2026-01-01").unwrap())
    .unwrap()
  let asset_roots = report.rows.filter(fn(row) { row.path == "Assets" })
  assert_eq(asset_roots.length(), 2)
  assert_eq(asset_roots[0].currency, "USD")
  assert_eq(asset_roots[0].rolled_balance, 1000L)
  assert_eq(asset_roots[1].currency, "JPY")
  assert_eq(asset_roots[1].rolled_balance, 1500L)
}
