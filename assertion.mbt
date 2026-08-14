///|
pub(all) struct AssertionResult {
  assertion : BalanceAssertion
  actual : Amount
  passed : Bool
  difference : Amount
} derive(Eq, @debug.Debug)

///|
pub(all) struct AssertionReport {
  results : Array[AssertionResult]
  passed : Int
  failed : Int
} derive(Eq, @debug.Debug)

///|
pub fn Journal::check_assertions(
  self : Journal,
) -> Result[AssertionReport, Diagnostic] {
  let results : Array[AssertionResult] = []
  let mut passed = 0
  let mut failed = 0
  for assertion in self.assertions {
    let actual = match self.balance_at(assertion.account, assertion.date) {
      Ok(value) => value
      Err(error) => return Err(error)
    }
    let difference_minor = match
      add_minor_checked(
        actual.minor,
        -assertion.expected.minor,
        line_location(assertion.source_line),
      ) {
      Ok(value) => value
      Err(error) => return Err(error)
    }
    let success = actual.minor == assertion.expected.minor
    if success {
      passed = passed + 1
    } else {
      failed = failed + 1
    }
    results.push({
      assertion,
      actual,
      passed: success,
      difference: Amount::from_minor(difference_minor, actual.currency),
    })
  }
  Ok({ results, passed, failed })
}

///|
pub fn AssertionReport::accepted(self : AssertionReport) -> Bool {
  self.failed == 0
}

///|
pub fn AssertionReport::to_text(
  self : AssertionReport,
  journal : Journal,
) -> String {
  let output = StringBuilder::new()
  output.write_string(
    "ASSERTIONS passed=" +
    self.passed.to_string() +
    " failed=" +
    self.failed.to_string(),
  )
  for result in self.results {
    let currency = journal.currency(result.actual.currency).unwrap()
    output.write_string(
      "\n" +
      (if result.passed { "PASS" } else { "FAIL" }) +
      " " +
      result.assertion.date.to_iso() +
      " " +
      result.assertion.account +
      " expected=" +
      result.assertion.expected.format(currency) +
      " actual=" +
      result.actual.format(currency) +
      " difference=" +
      result.difference.format(currency) +
      " " +
      currency.code,
    )
  }
  output.to_string()
}
