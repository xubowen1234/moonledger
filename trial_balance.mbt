///|
pub(all) struct TrialBalanceRow {
  account : String
  kind : AccountKind
  currency : String
  signed_balance : Int64
  debit : Int64
  credit : Int64
} derive(Eq, @debug.Debug)

///|
pub(all) struct TrialCurrencyTotal {
  currency : String
  debits : Int64
  credits : Int64
} derive(Eq, @debug.Debug)

///|
pub(all) struct TrialBalance {
  date : Date
  rows : Array[TrialBalanceRow]
  totals : Array[TrialCurrencyTotal]
  balanced : Bool
} derive(Eq, @debug.Debug)

///|
fn trial_total_for(
  rows : Array[TrialBalanceRow],
  code : String,
) -> Result[TrialCurrencyTotal, Diagnostic] {
  let mut debits = 0L
  let mut credits = 0L
  for row in rows {
    if row.currency == code {
      debits = match
        add_minor_checked(debits, row.debit, "trial.debits[" + code + "]") {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      credits = match
        add_minor_checked(credits, row.credit, "trial.credits[" + code + "]") {
        Ok(value) => value
        Err(error) => return Err(error)
      }
    }
  }
  Ok({ currency: code, debits, credits })
}

///|
pub fn Journal::trial_balance(
  self : Journal,
  date : Date,
) -> Result[TrialBalance, Diagnostic] {
  let rows : Array[TrialBalanceRow] = []
  for account in self.accounts {
    let balance = match self.balance_at(account.name, date) {
      Ok(value) => value.minor
      Err(error) => return Err(error)
    }
    rows.push({
      account: account.name,
      kind: account.kind,
      currency: account.currency,
      signed_balance: balance,
      debit: if balance > 0L {
        balance
      } else {
        0L
      },
      credit: if balance < 0L {
        -balance
      } else {
        0L
      },
    })
  }
  let totals : Array[TrialCurrencyTotal] = []
  let mut balanced = true
  for currency in self.currencies {
    let total = match trial_total_for(rows, currency.code) {
      Ok(value) => value
      Err(error) => return Err(error)
    }
    if total.debits != total.credits {
      balanced = false
    }
    totals.push(total)
  }
  Ok({ date, rows, totals, balanced })
}

///|
pub fn TrialBalance::to_text(self : TrialBalance, journal : Journal) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "TRIAL-BALANCE date=" +
    self.date.to_iso() +
    " balanced=" +
    self.balanced.to_string(),
  )
  for row in self.rows {
    let currency = journal.currency(row.currency).unwrap()
    output.write_string(
      "\n" +
      row.account +
      " kind=" +
      row.kind.name() +
      " debit=" +
      Amount::from_minor(row.debit, row.currency).format(currency) +
      " credit=" +
      Amount::from_minor(row.credit, row.currency).format(currency) +
      " " +
      row.currency,
    )
  }
  for total in self.totals {
    let currency = journal.currency(total.currency).unwrap()
    output.write_string(
      "\nTOTAL " +
      total.currency +
      " debit=" +
      Amount::from_minor(total.debits, total.currency).format(currency) +
      " credit=" +
      Amount::from_minor(total.credits, total.currency).format(currency),
    )
  }
  output.to_string()
}
