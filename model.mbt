///|
pub(all) enum AccountKind {
  Asset
  Liability
  Equity
  Income
  Expense
} derive(Eq, Hash, @debug.Debug)

///|
pub fn AccountKind::parse(value : String) -> Result[AccountKind, Diagnostic] {
  match value {
    "asset" => Ok(Asset)
    "liability" => Ok(Liability)
    "equity" => Ok(Equity)
    "income" => Ok(Income)
    "expense" => Ok(Expense)
    _ =>
      Err(
        Diagnostic::new(
          "account.kind.invalid", "account.kind", "account kind is not supported",
          "asset, liability, equity, income, or expense", value,
        ),
      )
  }
}

///|
pub fn AccountKind::name(self : AccountKind) -> String {
  match self {
    Asset => "asset"
    Liability => "liability"
    Equity => "equity"
    Income => "income"
    Expense => "expense"
  }
}

///|
pub fn AccountKind::normal_debit(self : AccountKind) -> Bool {
  match self {
    Asset | Expense => true
    Liability | Equity | Income => false
  }
}

///|
pub(all) struct Account {
  name : String
  kind : AccountKind
  currency : String
  opened : Date?
  closed : Date?
} derive(Eq, @debug.Debug)

///|
pub fn Account::new(
  name : String,
  kind : AccountKind,
  currency : String,
  opened? : Date? = None,
  closed? : Date? = None,
) -> Result[Account, Diagnostic] {
  if !valid_identifier(name) || !name.contains(":") {
    return Err(
      Diagnostic::new(
        "account.name.invalid", "account.name", "account name must be a bounded hierarchical identifier",
        "Name:Subaccount using letters, digits, :, -, _, or .", name,
      ),
    )
  }
  match (opened, closed) {
    (Some(start), Some(end)) if start.is_after(end) =>
      Err(
        Diagnostic::new(
          "account.range.invalid",
          "account",
          "account closes before it opens",
          "opened date not after closed date",
          start.to_iso() + ".." + end.to_iso(),
        ),
      )
    _ => Ok({ name, kind, currency, opened, closed })
  }
}

///|
pub fn Account::accepts_date(self : Account, date : Date) -> Bool {
  let after_open = match self.opened {
    Some(start) => !date.is_before(start)
    None => true
  }
  let before_close = match self.closed {
    Some(end) => !date.is_after(end)
    None => true
  }
  after_open && before_close
}

///|
pub(all) struct Posting {
  account : String
  amount : Amount
  note : String
  source_line : Int
} derive(Eq, @debug.Debug)

///|
pub fn Posting::new(
  account : String,
  amount : Amount,
  note? : String = "",
  source_line? : Int = 0,
) -> Posting {
  { account, amount, note, source_line }
}

///|
pub(all) struct Transaction {
  id : String
  date : Date
  payee : String
  postings : Array[Posting]
  tags : Array[String]
  source_line : Int
} derive(Eq, @debug.Debug)

///|
pub fn Transaction::new(
  id : String,
  date : Date,
  payee : String,
  postings : Array[Posting],
  tags? : Array[String] = [],
  source_line? : Int = 0,
) -> Result[Transaction, Diagnostic] {
  if !valid_identifier(id) {
    return Err(
      Diagnostic::new(
        "transaction.id.invalid", "transaction.id", "transaction id is not a valid bounded identifier",
        "letters, digits, -, _, or .", id,
      ),
    )
  }
  if payee.is_empty() || payee.length() > 240 {
    return Err(
      Diagnostic::new(
        "transaction.payee.invalid",
        "transaction.payee",
        "payee is empty or exceeds the safety limit",
        "1..240 characters",
        payee.length().to_string(),
      ),
    )
  }
  if postings.length() < 2 {
    return Err(
      Diagnostic::new(
        "transaction.postings.minimum",
        "transaction.postings",
        "a double-entry transaction needs at least two postings",
        "at least 2 postings",
        postings.length().to_string(),
      ),
    )
  }
  Ok({ id, date, payee, postings, tags, source_line })
}

///|
pub(all) struct BalanceAssertion {
  date : Date
  account : String
  expected : Amount
  source_line : Int
} derive(Eq, @debug.Debug)

///|
pub(all) struct Journal {
  currencies : Array[Currency]
  accounts : Array[Account]
  transactions : Array[Transaction]
  assertions : Array[BalanceAssertion]
} derive(Eq, @debug.Debug)

///|
pub fn Journal::empty() -> Journal {
  { currencies: [], accounts: [], transactions: [], assertions: [] }
}

///|
pub fn Journal::currency(self : Journal, code : String) -> Currency? {
  for currency in self.currencies {
    if currency.code == code {
      return Some(currency)
    }
  }
  None
}

///|
pub fn Journal::account(self : Journal, name : String) -> Account? {
  for account in self.accounts {
    if account.name == name {
      return Some(account)
    }
  }
  None
}

///|
pub fn Journal::transaction(self : Journal, id : String) -> Transaction? {
  for transaction in self.transactions {
    if transaction.id == id {
      return Some(transaction)
    }
  }
  None
}
