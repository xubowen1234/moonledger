///|
pub(all) struct CommandResult {
  exit_code : Int
  output : String
} derive(Eq, @debug.Debug)

///|
fn command_ok(output : String) -> CommandResult {
  { exit_code: 0, output }
}

///|
fn command_rejected(output : String) -> CommandResult {
  { exit_code: 1, output }
}

///|
fn command_invalid(output : String) -> CommandResult {
  { exit_code: 2, output }
}

///|
pub let help_text =
  #|MoonLedger 0.1.0
  #|Deterministic double-entry journal validation and financial analysis.
  #|
  #|USAGE:
  #|  moonledger validate   --journal TEXT
  #|  moonledger normalize  --journal TEXT
  #|  moonledger balance    --journal TEXT --account NAME --date YYYY-MM-DD
  #|  moonledger ledger     --journal TEXT --account NAME --start DATE --end DATE
  #|  moonledger trial      --journal TEXT --date YYYY-MM-DD
  #|  moonledger period     --journal TEXT --start DATE --end DATE
  #|  moonledger position   --journal TEXT --date YYYY-MM-DD
  #|  moonledger hierarchy  --journal TEXT --date YYYY-MM-DD
  #|  moonledger assertions --journal TEXT
  #|  moonledger stats      --journal TEXT
  #|  moonledger tag        --journal TEXT --tag NAME
  #|  moonledger payee      --journal TEXT --contains TEXT
  #|  moonledger demo
  #|
  #|TEXT INPUT: encode newlines as \n, tabs as \t, and backslashes as \\.
  #|AMOUNTS: exact fixed point; positive is debit and negative is credit.
  #|EXIT CODES: 0 success, 1 failed assertion/report invariant, 2 invalid input.

///|
fn decode_cli_text(value : String) -> Result[String, CommandResult] {
  let output = StringBuilder::new()
  let mut escaping = false
  for char in value {
    if escaping {
      match char {
        'n' => output.write_char('\n')
        'r' => output.write_char('\r')
        't' => output.write_char('\t')
        '\\' => output.write_char('\\')
        '"' => output.write_char('"')
        other =>
          return Err(
            command_invalid(
              "cli.escape.invalid: unsupported escape \\" + other.to_string(),
            ),
          )
      }
      escaping = false
    } else if char == '\\' {
      escaping = true
    } else {
      output.write_char(char)
    }
  }
  if escaping {
    Err(command_invalid("cli.escape.trailing: text ends with a backslash"))
  } else {
    Ok(output.to_string())
  }
}

///|
fn option_value(
  args : Array[String],
  name : String,
) -> Result[String, CommandResult] {
  let mut result : String? = None
  let mut index = 1
  while index < args.length() {
    if args[index] == name {
      if result is Some(_) {
        return Err(command_invalid("cli.option.duplicate: " + name))
      }
      if index + 1 >= args.length() {
        return Err(command_invalid("cli.option.value.missing: " + name))
      }
      result = Some(args[index + 1])
      index = index + 2
    } else {
      index = index + 1
    }
  }
  match result {
    Some(value) => decode_cli_text(value)
    None => Err(command_invalid("cli.option.missing: " + name))
  }
}

///|
fn has_flag(args : Array[String], flag : String) -> Bool {
  args.any(fn(value) { value == flag })
}

///|
fn journal_option(args : Array[String]) -> Result[Journal, CommandResult] {
  let source = match option_value(args, "--journal") {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  match parse_journal(source) {
    Ok(value) => Ok(value)
    Err(error) => Err(command_invalid(error.to_text()))
  }
}

///|
fn date_option(
  args : Array[String],
  name : String,
) -> Result[Date, CommandResult] {
  let source = match option_value(args, name) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  match Date::parse(source) {
    Ok(value) => Ok(value)
    Err(error) =>
      Err(
        command_invalid(error.with_location("option[" + name + "]").to_text()),
      )
  }
}

///|
fn validate_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  let stats = journal.stats()
  command_ok(
    "VALID currencies=" +
    stats.currencies.to_string() +
    " accounts=" +
    stats.accounts.to_string() +
    " transactions=" +
    stats.transactions.to_string() +
    " postings=" +
    stats.postings.to_string() +
    " assertions=" +
    stats.assertions.to_string(),
  )
}

///|
fn normalize_command(args : Array[String]) -> CommandResult {
  match journal_option(args) {
    Ok(journal) => command_ok(journal.canonical())
    Err(error) => error
  }
}

///|
fn balance_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  let account = match option_value(args, "--account") {
    Ok(value) => value
    Err(error) => return error
  }
  let date = match date_option(args, "--date") {
    Ok(value) => value
    Err(error) => return error
  }
  let balance = match journal.balance_at(account, date) {
    Ok(value) => value
    Err(error) => return command_invalid(error.to_text())
  }
  let currency = journal.currency(balance.currency).unwrap()
  command_ok(
    "BALANCE account=" +
    account +
    " date=" +
    date.to_iso() +
    " amount=" +
    balance.format(currency) +
    " " +
    currency.code,
  )
}

///|
fn ledger_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  let account_name = match option_value(args, "--account") {
    Ok(value) => value
    Err(error) => return error
  }
  let start = match date_option(args, "--start") {
    Ok(value) => value
    Err(error) => return error
  }
  let end = match date_option(args, "--end") {
    Ok(value) => value
    Err(error) => return error
  }
  let account = match journal.account(account_name) {
    Some(value) => value
    None =>
      return command_invalid(
        Diagnostic::new(
          "query.account.undeclared", "query.account", "account ledger references an undeclared account",
          "declared account", account_name,
        ).to_text(),
      )
  }
  match journal.account_ledger(account.name, start, end) {
    Ok(report) => {
      let currency = journal.currency(account.currency).unwrap()
      command_ok(
        if has_flag(args, "--json") {
          report.to_json(currency)
        } else {
          report.to_text(currency)
        },
      )
    }
    Err(error) => command_invalid(error.to_text())
  }
}

///|
fn trial_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  let date = match date_option(args, "--date") {
    Ok(value) => value
    Err(error) => return error
  }
  match journal.trial_balance(date) {
    Ok(report) =>
      if report.balanced {
        command_ok(
          if has_flag(args, "--json") {
            report.to_json(journal)
          } else {
            report.to_text(journal)
          },
        )
      } else {
        command_rejected(
          if has_flag(args, "--json") {
            report.to_json(journal)
          } else {
            report.to_text(journal)
          },
        )
      }
    Err(error) => command_invalid(error.to_text())
  }
}

///|
fn period_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  let start = match date_option(args, "--start") {
    Ok(value) => value
    Err(error) => return error
  }
  let end = match date_option(args, "--end") {
    Ok(value) => value
    Err(error) => return error
  }
  match journal.period_report(start, end) {
    Ok(report) =>
      command_ok(
        if has_flag(args, "--json") {
          report.to_json(journal)
        } else {
          report.to_text(journal)
        },
      )
    Err(error) => command_invalid(error.to_text())
  }
}

///|
fn position_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  let date = match date_option(args, "--date") {
    Ok(value) => value
    Err(error) => return error
  }
  match journal.position_report(date) {
    Ok(report) =>
      if report.balanced {
        command_ok(
          if has_flag(args, "--json") {
            report.to_json(journal)
          } else {
            report.to_text(journal)
          },
        )
      } else {
        command_rejected(
          if has_flag(args, "--json") {
            report.to_json(journal)
          } else {
            report.to_text(journal)
          },
        )
      }
    Err(error) => command_invalid(error.to_text())
  }
}

///|
fn hierarchy_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  let date = match date_option(args, "--date") {
    Ok(value) => value
    Err(error) => return error
  }
  match journal.hierarchy_report(date) {
    Ok(report) => command_ok(report.to_text(journal))
    Err(error) => command_invalid(error.to_text())
  }
}

///|
fn assertions_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  match journal.check_assertions() {
    Ok(report) =>
      if report.accepted() {
        command_ok(
          if has_flag(args, "--json") {
            report.to_json(journal)
          } else {
            report.to_text(journal)
          },
        )
      } else {
        command_rejected(
          if has_flag(args, "--json") {
            report.to_json(journal)
          } else {
            report.to_text(journal)
          },
        )
      }
    Err(error) => command_invalid(error.to_text())
  }
}

///|
fn stats_command(args : Array[String]) -> CommandResult {
  match journal_option(args) {
    Ok(journal) => {
      let stats = journal.stats()
      command_ok(
        if has_flag(args, "--json") {
          stats.to_json()
        } else {
          stats.to_text()
        },
      )
    }
    Err(error) => error
  }
}

///|
fn transaction_list_text(
  label : String,
  transactions : Array[Transaction],
) -> String {
  let output = StringBuilder::new()
  output.write_string(label + " count=" + transactions.length().to_string())
  for transaction in transactions {
    output.write_string(
      "\n" +
      transaction.date.to_iso() +
      " " +
      transaction.id +
      " " +
      quote_text(transaction.payee) +
      " postings=" +
      transaction.postings.length().to_string(),
    )
  }
  output.to_string()
}

///|
fn tag_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  let tag = match option_value(args, "--tag") {
    Ok(value) => value
    Err(error) => return error
  }
  command_ok(
    transaction_list_text("TAG name=" + tag, journal.transactions_with_tag(tag)),
  )
}

///|
fn payee_command(args : Array[String]) -> CommandResult {
  let journal = match journal_option(args) {
    Ok(value) => value
    Err(error) => return error
  }
  let fragment = match option_value(args, "--contains") {
    Ok(value) => value
    Err(error) => return error
  }
  command_ok(
    transaction_list_text(
      "PAYEE contains=" + quote_text(fragment),
      journal.transactions_by_payee(fragment),
    ),
  )
}

///|
pub fn demo_source() -> String {
  (
    #|currency USD 2
    #|
    #|account Assets:Cash asset USD open=2026-01-01
    #|account Equity:Opening equity USD
    #|account Income:Sales income USD
    #|account Expenses:Hosting expense USD
    #|
    #|tx open-001 2026-01-01 "Opening capital"
    #|  post Assets:Cash 1000.00 USD
    #|  post Equity:Opening -1000.00 USD
    #|  tag opening
    #|end
    #|
    #|tx sale-001 2026-01-12 "First sale"
    #|  post Assets:Cash 125.50 USD
    #|  post Income:Sales -125.50 USD
    #|  tag revenue
    #|end
    #|
    #|tx host-001 2026-01-20 "Hosting"
    #|  post Expenses:Hosting 25.50 USD
    #|  post Assets:Cash -25.50 USD
    #|end
    #|
    #|assert 2026-01-31 Assets:Cash 1100.00 USD
  )
}

///|
fn demo_command() -> CommandResult {
  let journal = parse_journal(demo_source()).unwrap()
  let date = Date::parse("2026-01-31").unwrap()
  let trial = journal.trial_balance(date).unwrap()
  let period = journal
    .period_report(Date::parse("2026-01-01").unwrap(), date)
    .unwrap()
  let assertions = journal.check_assertions().unwrap()
  command_ok(
    journal.stats().to_text() +
    "\n" +
    trial.to_text(journal) +
    "\n" +
    period.to_text(journal) +
    "\n" +
    assertions.to_text(journal),
  )
}

///|
pub fn execute(args : Array[String]) -> CommandResult {
  if args.is_empty() {
    return command_ok(help_text)
  }
  match args[0] {
    "help" | "--help" | "-h" => command_ok(help_text)
    "validate" => validate_command(args)
    "normalize" => normalize_command(args)
    "balance" => balance_command(args)
    "ledger" => ledger_command(args)
    "trial" => trial_command(args)
    "period" => period_command(args)
    "position" => position_command(args)
    "hierarchy" => hierarchy_command(args)
    "assertions" => assertions_command(args)
    "stats" => stats_command(args)
    "tag" => tag_command(args)
    "payee" => payee_command(args)
    "demo" => demo_command()
    other =>
      command_invalid("cli.command.unknown: " + other + "\n\n" + help_text)
  }
}
