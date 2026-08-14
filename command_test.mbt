///|
fn cli_source() -> String {
  demo_source().replace(old="\\", new="\\\\").replace(old="\n", new="\\n")
}

///|
test "CLI validates normalizes and queries balances" {
  let source = cli_source()
  assert_eq(execute(["validate", "--journal", source]), CommandResult::{
    exit_code: 0,
    output: "VALID currencies=1 accounts=4 transactions=3 postings=6 assertions=1",
  })
  let normalized = execute(["normalize", "--journal", source])
  assert_eq(normalized.exit_code, 0)
  assert_true(normalized.output.contains("post Assets:Cash 1000.00 USD"))
  assert_eq(
    execute([
      "balance", "--journal", source, "--account", "Assets:Cash", "--date", "2026-01-31",
    ]).output,
    "BALANCE account=Assets:Cash date=2026-01-31 amount=1100.00 USD",
  )
}

///|
test "CLI renders reports and transaction searches" {
  let source = cli_source()
  let trial = execute(["trial", "--journal", source, "--date", "2026-01-31"])
  assert_eq(trial.exit_code, 0)
  assert_true(trial.output.contains("balanced=true"))
  let period = execute([
    "period", "--journal", source, "--start", "2026-01-01", "--end", "2026-01-31",
  ])
  assert_true(period.output.contains("net=100.00"))
  let tag = execute(["tag", "--journal", source, "--tag", "revenue"])
  assert_true(tag.output.contains("sale-001"))
  let payee = execute(["payee", "--journal", source, "--contains", "Hosting"])
  assert_true(payee.output.contains("host-001"))
}

///|
test "CLI returns distinct rejected and invalid exit codes" {
  let failed_assertion = cli_source().replace(
    old="assert 2026-01-31 Assets:Cash 1100.00 USD",
    new="assert 2026-01-31 Assets:Cash 1099.00 USD",
  )
  let rejected = execute(["assertions", "--journal", failed_assertion])
  assert_eq(rejected.exit_code, 1)
  assert_true(rejected.output.contains("FAIL"))
  let invalid = execute([
    "validate",
    "--journal",
    cli_source().replace(old="-125.50", new="-120.00"),
  ])
  assert_eq(invalid.exit_code, 2)
  assert_true(invalid.output.contains("transaction.unbalanced"))
  assert_eq(execute(["balance"]).exit_code, 2)
  assert_eq(execute(["unknown"]).exit_code, 2)
}

///|
test "CLI demo and help are deterministic" {
  let demo = execute(["demo"])
  assert_eq(demo.exit_code, 0)
  assert_true(demo.output.has_prefix("STATS currencies=1"))
  assert_true(demo.output.contains("ASSERTIONS passed=1 failed=0"))
  assert_true(execute([]).output.contains("MoonLedger 0.1.0"))
}

///|
test "CLI emits deterministic structured JSON reports" {
  let source = cli_source()
  let trial = execute([
    "trial", "--journal", source, "--date", "2026-01-31", "--json",
  ])
  assert_true(
    trial.output.has_prefix("{\"date\":\"2026-01-31\",\"balanced\":true"),
  )
  assert_true(trial.output.contains("\"debits\":\"1125.50\""))
  let assertions = execute(["assertions", "--journal", source, "--json"])
  assert_true(assertions.output.contains("\"accepted\":true"))
  let stats = execute(["stats", "--journal", source, "--json"])
  assert_true(stats.output.contains("\"transactions\":3"))
}
