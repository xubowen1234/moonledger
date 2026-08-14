///|
fn is_command(value : String) -> Bool {
  value == "validate" ||
  value == "normalize" ||
  value == "balance" ||
  value == "ledger" ||
  value == "trial" ||
  value == "period" ||
  value == "position" ||
  value == "hierarchy" ||
  value == "assertions" ||
  value == "stats" ||
  value == "tag" ||
  value == "payee" ||
  value == "demo" ||
  value == "help" ||
  value == "--help" ||
  value == "-h"
}

///|
fn main {
  let raw_args = @env.args()
  let mut command_index = raw_args.length()
  for index, value in raw_args {
    if command_index == raw_args.length() && is_command(value) {
      command_index = index
    }
  }
  let args = if command_index < raw_args.length() {
    raw_args[command_index:].to_owned()
  } else {
    []
  }
  let result = @lib.execute(args)
  if !result.output.is_empty() {
    println(result.output)
  }
  @sys.exit(result.exit_code)
}
