///|
/// One posting enriched with transaction context and a running account balance.
pub(all) struct LedgerEntry {
  transaction_id : String
  date : Date
  payee : String
  account : String
  amount : Amount
  note : String
  tags : Array[String]
  running_balance : Amount
} derive(Eq, @debug.Debug)

///|
/// Account activity for a closed date range.
pub(all) struct AccountLedger {
  account : Account
  start : Date
  end : Date
  opening_balance : Amount
  entries : Array[LedgerEntry]
  closing_balance : Amount
} derive(Eq, @debug.Debug)

///|
pub fn AccountLedger::movement(self : AccountLedger) -> Amount {
  Amount::from_minor(
    self.closing_balance.minor - self.opening_balance.minor,
    self.account.currency,
  )
}

///|
fn sum_account_until(
  journal : Journal,
  account : String,
  date : Date,
  inclusive : Bool,
) -> Result[Int64, Diagnostic] {
  let mut balance = 0L
  for transaction in journal.transactions {
    let should_include = if inclusive {
      !transaction.date.is_after(date)
    } else {
      transaction.date.is_before(date)
    }
    if should_include {
      for posting in transaction.postings {
        if posting.account == account {
          balance = match
            add_minor_checked(
              balance,
              posting.amount.minor,
              "balance[" + account + "]",
            ) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
        }
      }
    }
  }
  Ok(balance)
}

///|
/// Return the signed debit-positive account balance through the supplied date.
pub fn Journal::balance_at(
  self : Journal,
  account_name : String,
  date : Date,
) -> Result[Amount, Diagnostic] {
  let account = match self.account(account_name) {
    Some(value) => value
    None =>
      return Err(
        Diagnostic::new(
          "query.account.undeclared", "query.account", "balance query references an undeclared account",
          "declared account", account_name,
        ),
      )
  }
  match sum_account_until(self, account.name, date, true) {
    Ok(value) => Ok(Amount::from_minor(value, account.currency))
    Err(error) => Err(error)
  }
}

///|
pub fn Journal::account_ledger(
  self : Journal,
  account_name : String,
  start : Date,
  end : Date,
) -> Result[AccountLedger, Diagnostic] {
  if start.is_after(end) {
    return Err(
      Diagnostic::new(
        "query.range.invalid",
        "query.range",
        "account ledger range is reversed",
        "start date on or before end date",
        start.to_iso() + ".." + end.to_iso(),
      ),
    )
  }
  let account = match self.account(account_name) {
    Some(value) => value
    None =>
      return Err(
        Diagnostic::new(
          "query.account.undeclared", "query.account", "account ledger references an undeclared account",
          "declared account", account_name,
        ),
      )
  }
  let opening_minor = match
    sum_account_until(self, account.name, start, false) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let entries : Array[LedgerEntry] = []
  let mut running = opening_minor
  for transaction in self.transactions {
    if transaction.date.in_closed_range(start, end) {
      for posting in transaction.postings {
        if posting.account == account.name {
          running = match
            add_minor_checked(
              running,
              posting.amount.minor,
              "ledger[" + account.name + "]",
            ) {
            Ok(value) => value
            Err(error) => return Err(error)
          }
          entries.push({
            transaction_id: transaction.id,
            date: transaction.date,
            payee: transaction.payee,
            account: account.name,
            amount: posting.amount,
            note: posting.note,
            tags: transaction.tags,
            running_balance: Amount::from_minor(running, account.currency),
          })
        }
      }
    }
  }
  Ok({
    account,
    start,
    end,
    opening_balance: Amount::from_minor(opening_minor, account.currency),
    entries,
    closing_balance: Amount::from_minor(running, account.currency),
  })
}

///|
/// Find transactions carrying an exact tag while retaining journal order.
pub fn Journal::transactions_with_tag(
  self : Journal,
  tag : String,
) -> Array[Transaction] {
  self.transactions.filter(fn(transaction) {
    transaction.tags.any(fn(value) { value == tag })
  })
}

///|
/// Find transactions whose payee contains a case-sensitive text fragment.
pub fn Journal::transactions_by_payee(
  self : Journal,
  fragment : String,
) -> Array[Transaction] {
  self.transactions.filter(fn(transaction) {
    transaction.payee.contains(fragment)
  })
}

///|
pub fn LedgerEntry::to_text(self : LedgerEntry, currency : Currency) -> String {
  self.date.to_iso() +
  " " +
  self.transaction_id +
  " " +
  quote_text(self.payee) +
  " amount=" +
  self.amount.format(currency) +
  " balance=" +
  self.running_balance.format(currency) +
  (if self.note.is_empty() { "" } else { " note=" + quote_text(self.note) })
}

///|
pub fn AccountLedger::to_text(
  self : AccountLedger,
  currency : Currency,
) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "ACCOUNT " +
    self.account.name +
    " " +
    self.start.to_iso() +
    ".." +
    self.end.to_iso() +
    " opening=" +
    self.opening_balance.format(currency) +
    " " +
    currency.code,
  )
  for entry in self.entries {
    output.write_string("\n" + entry.to_text(currency))
  }
  output.write_string(
    "\nCLOSING " + self.closing_balance.format(currency) + " " + currency.code,
  )
  output.to_string()
}
