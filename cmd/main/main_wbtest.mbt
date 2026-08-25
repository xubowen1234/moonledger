///|
fn test_reader(_path : String) -> Result[String, String] {
  Ok("unused")
}

///|
fn failing_reader(_path : String) -> Result[String, String] {
  Err("platform-specific error")
}

///|
test "file input is converted without changing journal content" {
  let source = "currency USD 2\n# path \\ data\n"
  let prepared = prepare_file_input(["validate", "--file", "journal.ledger"], fn(
    _path : String,
  ) -> Result[String, String] {
    Ok(source)
  }).unwrap()
  assert_eq(prepared[0], "validate")
  assert_eq(prepared[1], "--journal")
  assert_eq(prepared[2], "currency USD 2\\n# path \\\\ data\\n")
}

///|
test "file input rejects conflicting and malformed options" {
  assert_eq(
    prepare_file_input(
      ["validate", "--file", "a", "--journal", "text"],
      test_reader,
    ).unwrap_err().output,
    "cli.input.conflict: use either --file or --journal",
  )
  assert_eq(
    prepare_file_input(["validate", "--file", "a", "--file", "b"], test_reader).unwrap_err().output,
    "cli.option.duplicate: --file",
  )
  assert_eq(
    prepare_file_input(["validate", "--file"], test_reader).unwrap_err().output,
    "cli.option.value.missing: --file",
  )
}

///|
test "file input reports a stable read failure" {
  let result = prepare_file_input(
    ["validate", "--file", "missing.ledger"],
    failing_reader,
  ).unwrap_err()
  assert_eq(result.exit_code, 2)
  assert_eq(
    result.output,
    "cli.file.read: unable to read journal file: missing.ledger",
  )
}
