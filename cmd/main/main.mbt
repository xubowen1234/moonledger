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
fn invalid_result(message : String) -> @lib.CommandResult {
  { exit_code: 2, output: message }
}

///|
fn encode_journal_text(source : String) -> String {
  let output = StringBuilder::new()
  for char in source {
    match char {
      '\\' => output.write_string("\\\\")
      '\r' => output.write_string("\\r")
      '\n' => output.write_string("\\n")
      '\t' => output.write_string("\\t")
      other => output.write_char(other)
    }
  }
  output.to_string()
}

///|
fn prepare_file_input(
  args : Array[String],
  read_file : (String) -> Result[String, String],
) -> Result[Array[String], @lib.CommandResult] {
  let mut file_index : Int? = None
  let mut journal_count = 0
  for index, value in args {
    if value == "--file" {
      if file_index is Some(_) {
        return Err(invalid_result("cli.option.duplicate: --file"))
      }
      file_index = Some(index)
    } else if value == "--journal" {
      journal_count = journal_count + 1
    }
  }
  match file_index {
    None => Ok(args)
    Some(index) => {
      if journal_count > 0 {
        return Err(
          invalid_result("cli.input.conflict: use either --file or --journal"),
        )
      }
      if index + 1 >= args.length() {
        return Err(invalid_result("cli.option.value.missing: --file"))
      }
      let path = args[index + 1]
      let source = match read_file(path) {
        Ok(value) => value
        Err(_) =>
          return Err(
            invalid_result(
              "cli.file.read: unable to read journal file: " + path,
            ),
          )
      }
      let prepared : Array[String] = []
      let mut cursor = 0
      while cursor < args.length() {
        if cursor == index {
          prepared.push("--journal")
          prepared.push(encode_journal_text(source))
          cursor = cursor + 2
        } else {
          prepared.push(args[cursor])
          cursor = cursor + 1
        }
      }
      Ok(prepared)
    }
  }
}

///|
fn read_journal_file(path : String) -> Result[String, String] {
  Ok(@fs.read_file_to_string(path)) catch {
    _ => Err("read failed")
  }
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
  let result = match prepare_file_input(args, read_journal_file) {
    Ok(prepared) => @lib.execute(prepared)
    Err(error) => error
  }
  if !result.output.is_empty() {
    println(result.output)
  }
  @sys.exit(result.exit_code)
}
