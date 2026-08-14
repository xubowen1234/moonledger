///|
test "parses and formats exact currency amounts" {
  let usd = Currency::make("USD", 2).unwrap()
  assert_eq(Amount::parse("12", usd).unwrap().minor, 1200L)
  assert_eq(Amount::parse("-12.3", usd).unwrap().minor, -1230L)
  assert_eq(Amount::parse("+0.05", usd).unwrap().format(usd), "0.05")
  assert_eq(Amount::parse("1.234", usd).unwrap_err().code, "amount.precision")
}

///|
test "validates currency metadata and amount bounds" {
  assert_eq(
    Currency::make("usd", 2).unwrap_err().code,
    "currency.code.character",
  )
  assert_eq(
    Currency::make("USD", 7).unwrap_err().code,
    "currency.precision.range",
  )
  let usd = Currency::make("USD", 2).unwrap()
  assert_eq(
    Amount::parse("90000000000001.00", usd).unwrap_err().code,
    "amount.range",
  )
}

///|
test "validates Gregorian dates" {
  assert_eq(Date::parse("2024-02-29").unwrap().to_iso(), "2024-02-29")
  assert_eq(Date::parse("2023-02-29").unwrap_err().code, "date.day.range")
  assert_eq(Date::parse("2024/01/01").unwrap_err().code, "date.syntax")
}

///|
test "models account lifecycle and normal balance side" {
  let opened = Date::parse("2026-01-01").unwrap()
  let closed = Date::parse("2026-12-31").unwrap()
  let account = Account::new(
    "Assets:Cash",
    Asset,
    "USD",
    opened=Some(opened),
    closed=Some(closed),
  ).unwrap()
  assert_true(account.accepts_date(Date::parse("2026-06-01").unwrap()))
  assert_false(account.accepts_date(Date::parse("2027-01-01").unwrap()))
  assert_true((Asset : AccountKind).normal_debit())
  assert_false((Income : AccountKind).normal_debit())
}

///|
test "quoted text round trips supported escapes" {
  let value = "Acme \"North\"\nDesk"
  assert_eq(parse_quoted_tail(quote_text(value), "test").unwrap(), value)
  assert_eq(
    parse_quoted_tail("\"bad\\x\"", "test").unwrap_err().code,
    "text.escape.invalid",
  )
}
