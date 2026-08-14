///|
pub(all) struct PeriodAccountRow {
  account : String
  kind : AccountKind
  currency : String
  movement : Int64
  displayed_amount : Int64
} derive(Eq, @debug.Debug)

///|
pub(all) struct PeriodCurrencyTotal {
  currency : String
  income : Int64
  expenses : Int64
  net_income : Int64
} derive(Eq, @debug.Debug)

///|
pub(all) struct PeriodReport {
  start : Date
  end : Date
  rows : Array[PeriodAccountRow]
  totals : Array[PeriodCurrencyTotal]
} derive(Eq, @debug.Debug)

///|
fn account_movement_in_period(
  journal : Journal,
  account : Account,
  start : Date,
  end : Date,
) -> Result[Int64, Diagnostic] {
  let mut movement = 0L
  for transaction in journal.transactions {
    if transaction.date.in_closed_range(start, end) {
      for posting in transaction.postings {
        if posting.account == account.name {
          movement = match
            add_minor_checked(
              movement,
              posting.amount.minor,
              "period[" + account.name + "]",
            ) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
        }
      }
    }
  }
  Ok(movement)
}

///|
fn period_total_for(
  rows : Array[PeriodAccountRow],
  code : String,
) -> Result[PeriodCurrencyTotal, Diagnostic] {
  let mut income = 0L
  let mut expenses = 0L
  for row in rows {
    if row.currency == code {
      match row.kind {
        Income =>
          income = match
            add_minor_checked(
              income,
              row.displayed_amount,
              "period.income[" + code + "]",
            ) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
        Expense =>
          expenses = match
            add_minor_checked(
              expenses,
              row.displayed_amount,
              "period.expenses[" + code + "]",
            ) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
        _ => ()
      }
    }
  }
  let net_income = match
    add_minor_checked(income, -expenses, "period.net[" + code + "]") {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  Ok({ currency: code, income, expenses, net_income })
}

///|
pub fn Journal::period_report(
  self : Journal,
  start : Date,
  end : Date,
) -> Result[PeriodReport, Diagnostic] {
  if start.is_after(end) {
    return Err(
      Diagnostic::new(
        "report.range.invalid",
        "report.range",
        "period report range is reversed",
        "start date on or before end date",
        start.to_iso() + ".." + end.to_iso(),
      ),
    )
  }
  let rows : Array[PeriodAccountRow] = []
  for account in self.accounts {
    match account.kind {
      Income | Expense => {
        let movement = match
          account_movement_in_period(self, account, start, end) {
          Ok(value) => value
          Err(error) => return Err(error)
        }
        let displayed = if account.kind == Income {
          -movement
        } else {
          movement
        }
        rows.push({
          account: account.name,
          kind: account.kind,
          currency: account.currency,
          movement,
          displayed_amount: displayed,
        })
      }
      _ => ()
    }
  }
  let totals : Array[PeriodCurrencyTotal] = []
  for currency in self.currencies {
    match period_total_for(rows, currency.code) {
      Ok(value) => totals.push(value)
      Err(error) => return Err(error)
    }
  }
  Ok({ start, end, rows, totals })
}

///|
pub fn PeriodReport::to_text(self : PeriodReport, journal : Journal) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "PERIOD " + self.start.to_iso() + ".." + self.end.to_iso(),
  )
  for row in self.rows {
    let currency = journal.currency(row.currency).unwrap()
    output.write_string(
      "\n" +
      row.kind.name().to_upper() +
      " " +
      row.account +
      " " +
      Amount::from_minor(row.displayed_amount, row.currency).format(currency) +
      " " +
      row.currency,
    )
  }
  for total in self.totals {
    let currency = journal.currency(total.currency).unwrap()
    output.write_string(
      "\nTOTAL " +
      total.currency +
      " income=" +
      Amount::from_minor(total.income, total.currency).format(currency) +
      " expenses=" +
      Amount::from_minor(total.expenses, total.currency).format(currency) +
      " net=" +
      Amount::from_minor(total.net_income, total.currency).format(currency),
    )
  }
  output.to_string()
}
