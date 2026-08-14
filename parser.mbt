///|
fn parse_small_uint(
  source : String,
  location : String,
  maximum : Int,
) -> Result[Int, Diagnostic] {
  if source.is_empty() {
    return Err(
      Diagnostic::new(
        "integer.empty", location, "integer is empty", "decimal digits", "empty",
      ),
    )
  }
  let mut result = 0
  for char in source {
    if !is_ascii_digit(char) {
      return Err(
        Diagnostic::new(
          "integer.character.invalid",
          location,
          "integer contains a non-digit",
          "decimal digits",
          char.to_string(),
        ),
      )
    }
    result = result * 10 + char.to_int() - '0'.to_int()
    if result > maximum {
      return Err(
        Diagnostic::new(
          "integer.range",
          location,
          "integer exceeds the supported range",
          "0.." + maximum.to_string(),
          source,
        ),
      )
    }
  }
  Ok(result)
}

///|
fn source_lines(source : String) -> Array[String] {
  source
  .replace(old="\r\n", new="\n")
  .replace(old="\r", new="\n")
  .split("\n")
  .map(fn(line) { line.to_owned() })
  .collect()
}

///|
fn strip_comment(line : String) -> String {
  let chars : Array[Char] = line.to_array()
  let mut quoted = false
  let mut escaping = false
  for index, char in chars {
    if escaping {
      escaping = false
    } else if char == '\\' && quoted {
      escaping = true
    } else if char == '"' {
      quoted = !quoted
    } else if char == '#' && !quoted {
      return line[:index].to_owned().trim().to_owned()
    }
  }
  line.trim().to_owned()
}

///|
fn first_quote(source : String) -> Int? {
  for index, char in source {
    if char == '"' {
      return Some(index)
    }
  }
  None
}

///|
fn parse_currency_line(
  line : String,
  line_number : Int,
) -> Result[Currency, Diagnostic] {
  let words = split_words(line)
  if words.length() != 3 {
    return Err(
      Diagnostic::new(
        "currency.syntax",
        line_location(line_number),
        "currency declaration has the wrong field count",
        "currency CODE PRECISION",
        line,
      ),
    )
  }
  let precision = match
    parse_small_uint(words[2], line_location(line_number) + ".precision", 6) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  match Currency::make(words[1], precision) {
    Ok(value) => Ok(value)
    Err(error) => Err(error.with_location(line_location(line_number)))
  }
}

///|
fn parse_account_date_option(
  word : String,
  prefix : String,
  line_number : Int,
) -> Result[Date, Diagnostic] {
  if !word.has_prefix(prefix) || word.length() == prefix.length() {
    return Err(
      Diagnostic::new(
        "account.option.invalid",
        line_location(line_number),
        "account option is malformed",
        prefix + "YYYY-MM-DD",
        word,
      ),
    )
  }
  match Date::parse(word[prefix.length():].to_owned()) {
    Ok(value) => Ok(value)
    Err(error) => Err(error.with_location(line_location(line_number)))
  }
}

///|
fn parse_account_line(
  line : String,
  line_number : Int,
) -> Result[Account, Diagnostic] {
  let words = split_words(line)
  if words.length() < 4 || words.length() > 6 {
    return Err(
      Diagnostic::new(
        "account.syntax",
        line_location(line_number),
        "account declaration has the wrong field count",
        "account NAME KIND CURRENCY [open=DATE] [close=DATE]",
        line,
      ),
    )
  }
  let kind = match AccountKind::parse(words[2]) {
    Ok(value) => value
    Err(error) => return Err(error.with_location(line_location(line_number)))
  }
  let mut opened : Date? = None
  let mut closed : Date? = None
  for index = 4; index < words.length(); index = index + 1 {
    let option = words[index]
    if option.has_prefix("open=") {
      if opened is Some(_) {
        return Err(
          Diagnostic::new(
            "account.option.duplicate",
            line_location(line_number),
            "opened date appears more than once",
            "one open=DATE option",
            option,
          ),
        )
      }
      opened = Some(
        match parse_account_date_option(option, "open=", line_number) {
          Ok(value) => value
          Err(error) => return Err(error)
        },
      )
    } else if option.has_prefix("close=") {
      if closed is Some(_) {
        return Err(
          Diagnostic::new(
            "account.option.duplicate",
            line_location(line_number),
            "closed date appears more than once",
            "one close=DATE option",
            option,
          ),
        )
      }
      closed = Some(
        match parse_account_date_option(option, "close=", line_number) {
          Ok(value) => value
          Err(error) => return Err(error)
        },
      )
    } else {
      return Err(
        Diagnostic::new(
          "account.option.unknown",
          line_location(line_number),
          "account declaration contains an unknown option",
          "open=DATE or close=DATE",
          option,
        ),
      )
    }
  }
  match Account::new(words[1], kind, words[3], opened~, closed~) {
    Ok(value) => Ok(value)
    Err(error) => Err(error.with_location(line_location(line_number)))
  }
}

///|
fn parse_transaction_header(
  line : String,
  line_number : Int,
) -> Result[(String, Date, String), Diagnostic] {
  let quote = match first_quote(line) {
    Some(value) => value
    None =>
      return Err(
        Diagnostic::new(
          "transaction.syntax",
          line_location(line_number),
          "transaction header has no quoted payee",
          "tx ID YYYY-MM-DD \"PAYEE\"",
          line,
        ),
      )
  }
  let words = split_words(line[:quote].to_owned())
  if words.length() != 3 || words[0] != "tx" {
    return Err(
      Diagnostic::new(
        "transaction.syntax",
        line_location(line_number),
        "transaction header has the wrong fields",
        "tx ID YYYY-MM-DD \"PAYEE\"",
        line,
      ),
    )
  }
  if !valid_identifier(words[1]) {
    return Err(
      Diagnostic::new(
        "transaction.id.invalid",
        line_location(line_number),
        "transaction id is invalid",
        "bounded identifier",
        words[1],
      ),
    )
  }
  let date = match Date::parse(words[2]) {
    Ok(value) => value
    Err(error) => return Err(error.with_location(line_location(line_number)))
  }
  let payee = match
    parse_quoted_tail(line[quote:].to_owned(), line_location(line_number)) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  Ok((words[1], date, payee))
}

///|
fn currency_for_posting(
  currencies : Array[Currency],
  code : String,
  line_number : Int,
) -> Result[Currency, Diagnostic] {
  for currency in currencies {
    if currency.code == code {
      return Ok(currency)
    }
  }
  Err(
    Diagnostic::new(
      "posting.currency.undeclared",
      line_location(line_number),
      "posting uses a currency declared later or not at all",
      "previous currency declaration",
      code,
    ),
  )
}

///|
fn parse_posting_line(
  line : String,
  line_number : Int,
  currencies : Array[Currency],
) -> Result[Posting, Diagnostic] {
  let quote = first_quote(line)
  let prefix = match quote {
    Some(index) => line[:index].to_owned()
    None => line
  }
  let words = split_words(prefix)
  if words.length() != 4 || words[0] != "post" {
    return Err(
      Diagnostic::new(
        "posting.syntax",
        line_location(line_number),
        "posting has the wrong fields",
        "post ACCOUNT AMOUNT CURRENCY [\"NOTE\"]",
        line,
      ),
    )
  }
  if !valid_identifier(words[1]) {
    return Err(
      Diagnostic::new(
        "posting.account.invalid",
        line_location(line_number),
        "posting account name is invalid",
        "bounded hierarchical account name",
        words[1],
      ),
    )
  }
  let currency = match currency_for_posting(currencies, words[3], line_number) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let amount = match Amount::parse(words[2], currency) {
    Ok(value) => value
    Err(error) => return Err(error.with_location(line_location(line_number)))
  }
  let note = match quote {
    Some(index) =>
      match
        parse_quoted_tail(line[index:].to_owned(), line_location(line_number)) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
    None => ""
  }
  Ok(Posting::new(words[1], amount, note~, source_line=line_number))
}

///|
fn parse_tag_line(
  line : String,
  line_number : Int,
) -> Result[String, Diagnostic] {
  let words = split_words(line)
  if words.length() != 2 || words[0] != "tag" || !valid_identifier(words[1]) {
    Err(
      Diagnostic::new(
        "tag.syntax",
        line_location(line_number),
        "tag line is malformed",
        "tag IDENTIFIER",
        line,
      ),
    )
  } else {
    Ok(words[1])
  }
}

///|
fn parse_transaction_block(
  lines : Array[String],
  start : Int,
  currencies : Array[Currency],
) -> Result[(Transaction, Int), Diagnostic] {
  let header_line = start + 1
  let (id, date, payee) = match
    parse_transaction_header(strip_comment(lines[start]), header_line) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let postings : Array[Posting] = []
  let tags : Array[String] = []
  let mut index = start + 1
  let mut ended = false
  while index < lines.length() {
    let line_number = index + 1
    let line = strip_comment(lines[index])
    if line.is_empty() {
      index = index + 1
      continue
    }
    if line == "end" {
      ended = true
      index = index + 1
      break
    }
    if line.has_prefix("post ") {
      if postings.length() >= 256 {
        return Err(
          Diagnostic::new(
            "transaction.postings.limit",
            line_location(line_number),
            "transaction exceeds the posting safety limit",
            "at most 256 postings",
            postings.length().to_string(),
          ),
        )
      }
      match parse_posting_line(line, line_number, currencies) {
        Ok(posting) => postings.push(posting)
        Err(error) => return Err(error)
      }
    } else if line.has_prefix("tag ") {
      match parse_tag_line(line, line_number) {
        Ok(tag) => tags.push(tag)
        Err(error) => return Err(error)
      }
    } else {
      return Err(
        Diagnostic::new(
          "transaction.body.unknown",
          line_location(line_number),
          "transaction contains an unknown statement",
          "post, tag, or end",
          line,
        ),
      )
    }
    index = index + 1
  }
  if !ended {
    return Err(
      Diagnostic::new(
        "transaction.end.missing",
        line_location(header_line),
        "transaction block has no end marker",
        "end",
        "end of input",
      ),
    )
  }
  match
    Transaction::new(id, date, payee, postings, tags~, source_line=header_line) {
    Ok(value) => Ok((value, index))
    Err(error) => Err(error.with_location(line_location(header_line)))
  }
}

///|
fn parse_assertion_line(
  line : String,
  line_number : Int,
  currencies : Array[Currency],
) -> Result[BalanceAssertion, Diagnostic] {
  let words = split_words(line)
  if words.length() != 5 {
    return Err(
      Diagnostic::new(
        "assertion.syntax",
        line_location(line_number),
        "balance assertion has the wrong fields",
        "assert DATE ACCOUNT AMOUNT CURRENCY",
        line,
      ),
    )
  }
  let date = match Date::parse(words[1]) {
    Ok(value) => value
    Err(error) => return Err(error.with_location(line_location(line_number)))
  }
  let currency = match currency_for_posting(currencies, words[4], line_number) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let expected = match Amount::parse(words[3], currency) {
    Ok(value) => value
    Err(error) => return Err(error.with_location(line_location(line_number)))
  }
  Ok({ date, account: words[2], expected, source_line: line_number })
}

///|
/// Parse the MoonLedger 0.1 chart and journal format and validate all invariants.
pub fn parse_journal(source : String) -> Result[Journal, Diagnostic] {
  if source.length() > 8388608 {
    return Err(
      Diagnostic::new(
        "journal.limit",
        "journal",
        "journal exceeds the input safety limit",
        "at most 8388608 characters",
        source.length().to_string(),
      ),
    )
  }
  let lines = source_lines(source)
  if lines.length() > 100000 {
    return Err(
      Diagnostic::new(
        "journal.lines.limit",
        "journal",
        "journal exceeds the line safety limit",
        "at most 100000 lines",
        lines.length().to_string(),
      ),
    )
  }
  let currencies : Array[Currency] = []
  let accounts : Array[Account] = []
  let transactions : Array[Transaction] = []
  let assertions : Array[BalanceAssertion] = []
  let mut index = 0
  while index < lines.length() {
    let line_number = index + 1
    let line = strip_comment(lines[index])
    if line.is_empty() {
      index = index + 1
      continue
    }
    if line.has_prefix("currency ") {
      if currencies.length() >= 64 {
        return Err(
          Diagnostic::new(
            "currencies.limit",
            line_location(line_number),
            "journal exceeds the currency safety limit",
            "at most 64 currencies",
            currencies.length().to_string(),
          ),
        )
      }
      match parse_currency_line(line, line_number) {
        Ok(value) => currencies.push(value)
        Err(error) => return Err(error)
      }
      index = index + 1
    } else if line.has_prefix("account ") {
      if accounts.length() >= 4096 {
        return Err(
          Diagnostic::new(
            "accounts.limit",
            line_location(line_number),
            "journal exceeds the account safety limit",
            "at most 4096 accounts",
            accounts.length().to_string(),
          ),
        )
      }
      match parse_account_line(line, line_number) {
        Ok(value) => accounts.push(value)
        Err(error) => return Err(error)
      }
      index = index + 1
    } else if line.has_prefix("tx ") {
      if transactions.length() >= 50000 {
        return Err(
          Diagnostic::new(
            "transactions.limit",
            line_location(line_number),
            "journal exceeds the transaction safety limit",
            "at most 50000 transactions",
            transactions.length().to_string(),
          ),
        )
      }
      match parse_transaction_block(lines, index, currencies) {
        Ok((transaction, next)) => {
          transactions.push(transaction)
          index = next
        }
        Err(error) => return Err(error)
      }
    } else if line.has_prefix("assert ") {
      match parse_assertion_line(line, line_number, currencies) {
        Ok(value) => assertions.push(value)
        Err(error) => return Err(error)
      }
      index = index + 1
    } else if line == "end" {
      return Err(
        Diagnostic::new(
          "transaction.end.orphan",
          line_location(line_number),
          "end marker appears outside a transaction",
          "top-level declaration",
          line,
        ),
      )
    } else {
      return Err(
        Diagnostic::new(
          "journal.statement.unknown",
          line_location(line_number),
          "journal contains an unknown statement",
          "currency, account, tx, or assert",
          line,
        ),
      )
    }
  }
  let journal = { currencies, accounts, transactions, assertions }
  match validate_journal(journal) {
    Ok(_) => Ok(journal)
    Err(error) => Err(error)
  }
}
