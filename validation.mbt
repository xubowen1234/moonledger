///|
fn duplicate_string(values : Array[String]) -> String? {
  for index, value in values {
    for other = index + 1; other < values.length(); other = other + 1 {
      if value == values[other] {
        return Some(value)
      }
    }
  }
  None
}

///|
fn validate_declarations(journal : Journal) -> Result[Unit, Diagnostic] {
  if journal.currencies.is_empty() {
    return Err(
      Diagnostic::new(
        "journal.currencies.empty", "journal.currencies", "journal declares no currencies",
        "at least one currency declaration", "none",
      ),
    )
  }
  if journal.accounts.is_empty() {
    return Err(
      Diagnostic::new(
        "journal.accounts.empty", "journal.accounts", "journal declares no accounts",
        "at least two accounts", "none",
      ),
    )
  }
  let currency_codes = journal.currencies.map(fn(value) { value.code })
  match duplicate_string(currency_codes) {
    Some(value) =>
      return Err(
        Diagnostic::new(
          "currency.duplicate", "journal.currencies", "currency code is declared more than once",
          "unique currency codes", value,
        ),
      )
    None => ()
  }
  let account_names = journal.accounts.map(fn(value) { value.name })
  match duplicate_string(account_names) {
    Some(value) =>
      return Err(
        Diagnostic::new(
          "account.duplicate", "journal.accounts", "account name is declared more than once",
          "unique account names", value,
        ),
      )
    None => ()
  }
  for account in journal.accounts {
    if journal.currency(account.currency) is None {
      return Err(
        Diagnostic::new(
          "account.currency.undeclared",
          "account[" + account.name + "]",
          "account references an undeclared currency",
          "declared currency code",
          account.currency,
        ),
      )
    }
  }
  Ok(())
}

///|
fn currency_total(
  transaction : Transaction,
  code : String,
) -> Result[Int64, Diagnostic] {
  let mut total = 0L
  for posting in transaction.postings {
    if posting.amount.currency == code {
      total = match
        add_minor_checked(
          total,
          posting.amount.minor,
          line_location(posting.source_line),
        ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
    }
  }
  Ok(total)
}

///|
fn validate_transaction(
  journal : Journal,
  transaction : Transaction,
) -> Result[Unit, Diagnostic] {
  let location = line_location(transaction.source_line)
  match duplicate_string(transaction.tags) {
    Some(value) =>
      return Err(
        Diagnostic::new(
          "transaction.tag.duplicate", location, "transaction repeats a tag", "unique tags",
          value,
        ),
      )
    None => ()
  }
  let used_currencies : Array[String] = []
  for posting in transaction.postings {
    let posting_location = line_location(posting.source_line)
    if posting.amount.is_zero() {
      return Err(
        Diagnostic::new(
          "posting.amount.zero", posting_location, "zero-value posting is not permitted",
          "non-zero exact amount", "0",
        ),
      )
    }
    let account = match journal.account(posting.account) {
      Some(value) => value
      None =>
        return Err(
          Diagnostic::new(
            "posting.account.undeclared",
            posting_location,
            "posting references an undeclared account",
            "declared account",
            posting.account,
          ),
        )
    }
    if account.currency != posting.amount.currency {
      return Err(
        Diagnostic::new(
          "posting.currency.mismatch",
          posting_location,
          "posting currency differs from account currency",
          account.currency,
          posting.amount.currency,
        ),
      )
    }
    if !account.accepts_date(transaction.date) {
      return Err(
        Diagnostic::new(
          "posting.account.inactive",
          posting_location,
          "posting date is outside the account lifecycle",
          "date between account open and close bounds",
          transaction.date.to_iso(),
        ),
      )
    }
    if !used_currencies.any(fn(code) { code == posting.amount.currency }) {
      used_currencies.push(posting.amount.currency)
    }
  }
  for code in used_currencies {
    let total = match currency_total(transaction, code) {
      Ok(value) => value
      Err(error) => return Err(error)
    }
    if total != 0L {
      let currency = journal.currency(code).unwrap()
      return Err(
        Diagnostic::new(
          "transaction.unbalanced",
          location,
          "transaction postings do not balance within a currency",
          "0 " + code,
          Amount::from_minor(total, code).format(currency) + " " + code,
        ),
      )
    }
  }
  Ok(())
}

///|
fn validate_transactions(journal : Journal) -> Result[Unit, Diagnostic] {
  let ids = journal.transactions.map(fn(value) { value.id })
  match duplicate_string(ids) {
    Some(value) =>
      return Err(
        Diagnostic::new(
          "transaction.id.duplicate", "journal.transactions", "transaction id is used more than once",
          "unique transaction identifiers", value,
        ),
      )
    None => ()
  }
  let mut previous : Date? = None
  for transaction in journal.transactions {
    match previous {
      Some(date) if transaction.date.is_before(date) =>
        return Err(
          Diagnostic::new(
            "transaction.order",
            line_location(transaction.source_line),
            "transactions are not in chronological order",
            "date on or after " + date.to_iso(),
            transaction.date.to_iso(),
          ),
        )
      _ => ()
    }
    match validate_transaction(journal, transaction) {
      Ok(_) => ()
      Err(error) => return Err(error)
    }
    previous = Some(transaction.date)
  }
  Ok(())
}

///|
fn validate_assertions(journal : Journal) -> Result[Unit, Diagnostic] {
  for assertion in journal.assertions {
    let location = line_location(assertion.source_line)
    let account = match journal.account(assertion.account) {
      Some(value) => value
      None =>
        return Err(
          Diagnostic::new(
            "assertion.account.undeclared",
            location,
            "assertion references an undeclared account",
            "declared account",
            assertion.account,
          ),
        )
    }
    if account.currency != assertion.expected.currency {
      return Err(
        Diagnostic::new(
          "assertion.currency.mismatch",
          location,
          "assertion currency differs from account currency",
          account.currency,
          assertion.expected.currency,
        ),
      )
    }
  }
  Ok(())
}

///|
/// Verify all static journal invariants. This does not evaluate balance assertions.
pub fn validate_journal(journal : Journal) -> Result[Unit, Diagnostic] {
  match validate_declarations(journal) {
    Ok(_) => ()
    Err(error) => return Err(error)
  }
  match validate_transactions(journal) {
    Ok(_) => ()
    Err(error) => return Err(error)
  }
  validate_assertions(journal)
}
