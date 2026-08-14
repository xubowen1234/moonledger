///|
fn account_option_text(account : Account) -> String {
  let output = StringBuilder::new()
  match account.opened {
    Some(date) => output.write_string(" open=" + date.to_iso())
    None => ()
  }
  match account.closed {
    Some(date) => output.write_string(" close=" + date.to_iso())
    None => ()
  }
  output.to_string()
}

///|
/// Render a validated journal using stable spacing, dates, amounts, and quoting.
pub fn Journal::canonical(self : Journal) -> String {
  let output = StringBuilder::new()
  for currency in self.currencies {
    output.write_string(
      "currency " + currency.code + " " + currency.precision.to_string() + "\n",
    )
  }
  if !self.currencies.is_empty() && !self.accounts.is_empty() {
    output.write_char('\n')
  }
  for account in self.accounts {
    output.write_string(
      "account " +
      account.name +
      " " +
      account.kind.name() +
      " " +
      account.currency +
      account_option_text(account) +
      "\n",
    )
  }
  for transaction in self.transactions {
    output.write_string(
      "\ntx " +
      transaction.id +
      " " +
      transaction.date.to_iso() +
      " " +
      quote_text(transaction.payee) +
      "\n",
    )
    for posting in transaction.postings {
      let currency = self.currency(posting.amount.currency).unwrap()
      output.write_string(
        "  post " +
        posting.account +
        " " +
        posting.amount.format(currency) +
        " " +
        posting.amount.currency,
      )
      if !posting.note.is_empty() {
        output.write_string(" " + quote_text(posting.note))
      }
      output.write_char('\n')
    }
    for tag in transaction.tags {
      output.write_string("  tag " + tag + "\n")
    }
    output.write_string("end\n")
  }
  for assertion in self.assertions {
    let currency = self.currency(assertion.expected.currency).unwrap()
    output.write_string(
      "\nassert " +
      assertion.date.to_iso() +
      " " +
      assertion.account +
      " " +
      assertion.expected.format(currency) +
      " " +
      assertion.expected.currency +
      "\n",
    )
  }
  output.to_string()
}

///|
pub fn normalize_journal(source : String) -> Result[String, Diagnostic] {
  match parse_journal(source) {
    Ok(journal) => Ok(journal.canonical())
    Err(error) => Err(error)
  }
}
