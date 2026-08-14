///|
fn json_escape(value : String) -> String {
  let output = StringBuilder::new()
  for char in value {
    match char {
      '"' => output.write_string("\\\"")
      '\\' => output.write_string("\\\\")
      '\n' => output.write_string("\\n")
      '\r' => output.write_string("\\r")
      '\t' => output.write_string("\\t")
      other => output.write_char(other)
    }
  }
  output.to_string()
}

///|
fn json_quote(value : String) -> String {
  "\"" + json_escape(value) + "\""
}

///|
fn json_bool(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
fn json_date(value : Date?) -> String {
  match value {
    Some(date) => json_quote(date.to_iso())
    None => "null"
  }
}

///|
pub fn AccountLedger::to_json(
  self : AccountLedger,
  currency : Currency,
) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "{\"account\":" +
    json_quote(self.account.name) +
    ",\"currency\":" +
    json_quote(currency.code) +
    ",\"start\":" +
    json_quote(self.start.to_iso()) +
    ",\"end\":" +
    json_quote(self.end.to_iso()) +
    ",\"opening\":" +
    json_quote(self.opening_balance.format(currency)) +
    ",\"entries\":[",
  )
  for index, entry in self.entries {
    if index > 0 {
      output.write_char(',')
    }
    output.write_string(
      "{\"transaction_id\":" +
      json_quote(entry.transaction_id) +
      ",\"date\":" +
      json_quote(entry.date.to_iso()) +
      ",\"payee\":" +
      json_quote(entry.payee) +
      ",\"amount\":" +
      json_quote(entry.amount.format(currency)) +
      ",\"running_balance\":" +
      json_quote(entry.running_balance.format(currency)) +
      ",\"note\":" +
      json_quote(entry.note) +
      "}",
    )
  }
  output.write_string(
    "],\"closing\":" + json_quote(self.closing_balance.format(currency)) + "}",
  )
  output.to_string()
}

///|
pub fn TrialBalance::to_json(self : TrialBalance, journal : Journal) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "{\"date\":" +
    json_quote(self.date.to_iso()) +
    ",\"balanced\":" +
    json_bool(self.balanced) +
    ",\"rows\":[",
  )
  for index, row in self.rows {
    if index > 0 {
      output.write_char(',')
    }
    let currency = journal.currency(row.currency).unwrap()
    output.write_string(
      "{\"account\":" +
      json_quote(row.account) +
      ",\"kind\":" +
      json_quote(row.kind.name()) +
      ",\"currency\":" +
      json_quote(row.currency) +
      ",\"debit\":" +
      json_quote(Amount::from_minor(row.debit, row.currency).format(currency)) +
      ",\"credit\":" +
      json_quote(Amount::from_minor(row.credit, row.currency).format(currency)) +
      "}",
    )
  }
  output.write_string("],\"totals\":[")
  for index, total in self.totals {
    if index > 0 {
      output.write_char(',')
    }
    let currency = journal.currency(total.currency).unwrap()
    output.write_string(
      "{\"currency\":" +
      json_quote(total.currency) +
      ",\"debits\":" +
      json_quote(
        Amount::from_minor(total.debits, total.currency).format(currency),
      ) +
      ",\"credits\":" +
      json_quote(
        Amount::from_minor(total.credits, total.currency).format(currency),
      ) +
      "}",
    )
  }
  output.write_string("]}")
  output.to_string()
}

///|
pub fn PeriodReport::to_json(self : PeriodReport, journal : Journal) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "{\"start\":" +
    json_quote(self.start.to_iso()) +
    ",\"end\":" +
    json_quote(self.end.to_iso()) +
    ",\"rows\":[",
  )
  for index, row in self.rows {
    if index > 0 {
      output.write_char(',')
    }
    let currency = journal.currency(row.currency).unwrap()
    output.write_string(
      "{\"account\":" +
      json_quote(row.account) +
      ",\"kind\":" +
      json_quote(row.kind.name()) +
      ",\"currency\":" +
      json_quote(row.currency) +
      ",\"amount\":" +
      json_quote(
        Amount::from_minor(row.displayed_amount, row.currency).format(currency),
      ) +
      "}",
    )
  }
  output.write_string("],\"totals\":[")
  for index, total in self.totals {
    if index > 0 {
      output.write_char(',')
    }
    let currency = journal.currency(total.currency).unwrap()
    output.write_string(
      "{\"currency\":" +
      json_quote(total.currency) +
      ",\"income\":" +
      json_quote(
        Amount::from_minor(total.income, total.currency).format(currency),
      ) +
      ",\"expenses\":" +
      json_quote(
        Amount::from_minor(total.expenses, total.currency).format(currency),
      ) +
      ",\"net_income\":" +
      json_quote(
        Amount::from_minor(total.net_income, total.currency).format(currency),
      ) +
      "}",
    )
  }
  output.write_string("]}")
  output.to_string()
}

///|
pub fn PositionReport::to_json(
  self : PositionReport,
  journal : Journal,
) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "{\"date\":" +
    json_quote(self.date.to_iso()) +
    ",\"balanced\":" +
    json_bool(self.balanced) +
    ",\"totals\":[",
  )
  for index, total in self.totals {
    if index > 0 {
      output.write_char(',')
    }
    let currency = journal.currency(total.currency).unwrap()
    output.write_string(
      "{\"currency\":" +
      json_quote(total.currency) +
      ",\"assets\":" +
      json_quote(
        Amount::from_minor(total.assets, total.currency).format(currency),
      ) +
      ",\"liabilities\":" +
      json_quote(
        Amount::from_minor(total.liabilities, total.currency).format(currency),
      ) +
      ",\"equity\":" +
      json_quote(
        Amount::from_minor(total.equity, total.currency).format(currency),
      ) +
      ",\"current_earnings\":" +
      json_quote(
        Amount::from_minor(total.current_earnings, total.currency).format(
          currency,
        ),
      ) +
      ",\"difference\":" +
      json_quote(
        Amount::from_minor(total.difference, total.currency).format(currency),
      ) +
      "}",
    )
  }
  output.write_string("]}")
  output.to_string()
}

///|
pub fn AssertionReport::to_json(
  self : AssertionReport,
  journal : Journal,
) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "{\"accepted\":" +
    json_bool(self.accepted()) +
    ",\"passed\":" +
    self.passed.to_string() +
    ",\"failed\":" +
    self.failed.to_string() +
    ",\"results\":[",
  )
  for index, result in self.results {
    if index > 0 {
      output.write_char(',')
    }
    let currency = journal.currency(result.actual.currency).unwrap()
    output.write_string(
      "{\"date\":" +
      json_quote(result.assertion.date.to_iso()) +
      ",\"account\":" +
      json_quote(result.assertion.account) +
      ",\"currency\":" +
      json_quote(currency.code) +
      ",\"passed\":" +
      json_bool(result.passed) +
      ",\"expected\":" +
      json_quote(result.assertion.expected.format(currency)) +
      ",\"actual\":" +
      json_quote(result.actual.format(currency)) +
      ",\"difference\":" +
      json_quote(result.difference.format(currency)) +
      "}",
    )
  }
  output.write_string("]}")
  output.to_string()
}

///|
pub fn JournalStats::to_json(self : JournalStats) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "{\"currencies\":" +
    self.currencies.to_string() +
    ",\"accounts\":" +
    self.accounts.to_string() +
    ",\"transactions\":" +
    self.transactions.to_string() +
    ",\"postings\":" +
    self.postings.to_string() +
    ",\"assertions\":" +
    self.assertions.to_string() +
    ",\"first_date\":" +
    json_date(self.first_date) +
    ",\"last_date\":" +
    json_date(self.last_date) +
    ",\"tags\":[",
  )
  for index, usage in self.tags {
    if index > 0 {
      output.write_char(',')
    }
    output.write_string(
      "{\"tag\":" +
      json_quote(usage.tag) +
      ",\"transactions\":" +
      usage.transactions.to_string() +
      ",\"postings\":" +
      usage.postings.to_string() +
      "}",
    )
  }
  output.write_string("]}")
  output.to_string()
}
