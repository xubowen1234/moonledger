///|
pub(all) struct PositionCurrencyTotal {
  currency : String
  assets : Int64
  liabilities : Int64
  equity : Int64
  income : Int64
  expenses : Int64
  current_earnings : Int64
  right_side : Int64
  difference : Int64
} derive(Eq, @debug.Debug)

///|
pub(all) struct PositionReport {
  date : Date
  totals : Array[PositionCurrencyTotal]
  balanced : Bool
} derive(Eq, @debug.Debug)

///|
fn position_add(
  current : Int64,
  amount : Int64,
  field : String,
  code : String,
) -> Result[Int64, Diagnostic] {
  add_minor_checked(current, amount, "position." + field + "[" + code + "]")
}

///|
fn position_for_currency(
  journal : Journal,
  date : Date,
  code : String,
) -> Result[PositionCurrencyTotal, Diagnostic] {
  let mut assets = 0L
  let mut liabilities = 0L
  let mut equity = 0L
  let mut income = 0L
  let mut expenses = 0L
  for account in journal.accounts {
    if account.currency == code {
      let signed = match journal.balance_at(account.name, date) {
        Ok(value) => value.minor
        Err(error) => return Err(error)
      }
      match account.kind {
        Asset =>
          assets = match position_add(assets, signed, "assets", code) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
        Liability =>
          liabilities = match
            position_add(liabilities, -signed, "liabilities", code) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
        Equity =>
          equity = match position_add(equity, -signed, "equity", code) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
        Income =>
          income = match position_add(income, -signed, "income", code) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
        Expense =>
          expenses = match position_add(expenses, signed, "expenses", code) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
      }
    }
  }
  let current_earnings = match
    position_add(income, -expenses, "earnings", code) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let liabilities_equity = match
    position_add(liabilities, equity, "right", code) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let right_side = match
    position_add(liabilities_equity, current_earnings, "right", code) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let difference = match position_add(assets, -right_side, "difference", code) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  Ok({
    currency: code,
    assets,
    liabilities,
    equity,
    income,
    expenses,
    current_earnings,
    right_side,
    difference,
  })
}

///|
/// Produce assets = liabilities + equity + unclosed current earnings per currency.
pub fn Journal::position_report(
  self : Journal,
  date : Date,
) -> Result[PositionReport, Diagnostic] {
  let totals : Array[PositionCurrencyTotal] = []
  let mut balanced = true
  for currency in self.currencies {
    let total = match position_for_currency(self, date, currency.code) {
      Ok(value) => value
      Err(error) => return Err(error)
    }
    if total.difference != 0L {
      balanced = false
    }
    totals.push(total)
  }
  Ok({ date, totals, balanced })
}

///|
pub fn PositionReport::to_text(
  self : PositionReport,
  journal : Journal,
) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "POSITION date=" +
    self.date.to_iso() +
    " balanced=" +
    self.balanced.to_string(),
  )
  for total in self.totals {
    let currency = journal.currency(total.currency).unwrap()
    output.write_string(
      "\n" +
      total.currency +
      " assets=" +
      Amount::from_minor(total.assets, total.currency).format(currency) +
      " liabilities=" +
      Amount::from_minor(total.liabilities, total.currency).format(currency) +
      " equity=" +
      Amount::from_minor(total.equity, total.currency).format(currency) +
      " current-earnings=" +
      Amount::from_minor(total.current_earnings, total.currency).format(
        currency,
      ) +
      " right-side=" +
      Amount::from_minor(total.right_side, total.currency).format(currency) +
      " difference=" +
      Amount::from_minor(total.difference, total.currency).format(currency),
    )
  }
  output.to_string()
}
