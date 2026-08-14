///|
fn is_ascii_digit(value : Char) -> Bool {
  value >= '0' && value <= '9'
}

///|
fn is_ascii_upper(value : Char) -> Bool {
  value >= 'A' && value <= 'Z'
}

///|
fn is_ascii_lower(value : Char) -> Bool {
  value >= 'a' && value <= 'z'
}

///|
fn is_identifier_char(value : Char) -> Bool {
  is_ascii_upper(value) ||
  is_ascii_lower(value) ||
  is_ascii_digit(value) ||
  value == ':' ||
  value == '-' ||
  value == '_' ||
  value == '.'
}

///|
fn valid_identifier(value : String) -> Bool {
  if value.is_empty() || value.length() > 96 {
    return false
  }
  for char in value {
    if !is_identifier_char(char) {
      return false
    }
  }
  true
}

///|
pub fn split_words(value : String) -> Array[String] {
  value
  .trim()
  .split(" ")
  .filter(fn(part) { !part.is_empty() })
  .map(fn(part) { part.to_owned() })
  .collect()
}

///|
pub fn join_strings(values : Array[String], separator : String) -> String {
  let output = StringBuilder::new()
  for index, value in values {
    if index > 0 {
      output.write_string(separator)
    }
    output.write_string(value)
  }
  output.to_string()
}

///|
pub fn quote_text(value : String) -> String {
  let output = StringBuilder::new()
  output.write_char('"')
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
  output.write_char('"')
  output.to_string()
}

///|
pub fn parse_quoted_tail(
  source : String,
  location : String,
) -> Result[String, Diagnostic] {
  let value = source.trim().to_owned()
  if value.length() < 2 || value[0] != '"' || value[value.length() - 1] != '"' {
    return Err(
      Diagnostic::new(
        "text.quote.invalid", location, "text must be enclosed in double quotes",
        "quoted text", value,
      ),
    )
  }
  let output = StringBuilder::new()
  let mut escaping = false
  let chars : Array[Char] = value[1:value.length() - 1].to_owned().to_array()
  for char in chars {
    if escaping {
      match char {
        '"' => output.write_char('"')
        '\\' => output.write_char('\\')
        'n' => output.write_char('\n')
        'r' => output.write_char('\r')
        't' => output.write_char('\t')
        other =>
          return Err(
            Diagnostic::new(
              "text.escape.invalid",
              location,
              "quoted text contains an unsupported escape",
              "\\\", \\\\, \\n, \\r, or \\t",
              "\\" + other.to_string(),
            ),
          )
      }
      escaping = false
    } else if char == '\\' {
      escaping = true
    } else if char == '"' {
      return Err(
        Diagnostic::new(
          "text.quote.unescaped", location, "quoted text contains an unescaped quote",
          "\\\"", "\"",
        ),
      )
    } else {
      output.write_char(char)
    }
  }
  if escaping {
    Err(
      Diagnostic::new(
        "text.escape.trailing", location, "quoted text ends with an incomplete escape",
        "escaped character", "end of text",
      ),
    )
  } else {
    Ok(output.to_string())
  }
}
