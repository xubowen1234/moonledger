///|
/// Currency metadata. Precision is the number of fractional decimal digits.
pub(all) struct Currency {
  code : String
  precision : Int
} derive(Eq, Hash, @debug.Debug)

///|
pub fn Currency::make(
  code : String,
  precision : Int,
) -> Result[Currency, Diagnostic] {
  if code.length() < 2 || code.length() > 8 {
    return Err(
      Diagnostic::new(
        "currency.code.length", "currency.code", "currency code has an unsupported length",
        "2..8 uppercase letters or digits", code,
      ),
    )
  }
  for char in code {
    if !is_ascii_upper(char) && !is_ascii_digit(char) {
      return Err(
        Diagnostic::new(
          "currency.code.character",
          "currency.code",
          "currency code contains an invalid character",
          "uppercase ASCII letters or digits",
          char.to_string(),
        ),
      )
    }
  }
  if precision < 0 || precision > 6 {
    return Err(
      Diagnostic::new(
        "currency.precision.range",
        "currency.precision",
        "currency precision is outside the supported range",
        "0..6",
        precision.to_string(),
      ),
    )
  }
  Ok({ code, precision })
}

///|
fn power_of_ten(precision : Int) -> Int64 {
  let mut result = 1L
  let mut index = 0
  while index < precision {
    result = result * 10L
    index = index + 1
  }
  result
}

///|
/// Exact fixed-point amount stored as minor units.
pub(all) struct Amount {
  minor : Int64
  currency : String
} derive(Eq, Hash, @debug.Debug)

///|
pub fn Amount::zero(currency : String) -> Amount {
  { minor: 0L, currency }
}

///|
pub fn Amount::from_minor(minor : Int64, currency : String) -> Amount {
  { minor, currency }
}

///|
fn parse_amount_digits(
  source : String,
  location : String,
) -> Result[Int64, Diagnostic] {
  if source.is_empty() {
    return Err(
      Diagnostic::new(
        "amount.digits.empty", location, "amount component is empty", "decimal digits",
        "empty",
      ),
    )
  }
  let mut result = 0L
  for char in source {
    if !is_ascii_digit(char) {
      return Err(
        Diagnostic::new(
          "amount.character.invalid",
          location,
          "amount contains a non-decimal character",
          "decimal digits",
          char.to_string(),
        ),
      )
    }
    let digit = (char.to_int() - '0'.to_int()).to_int64()
    if result > 900000000000000L {
      return Err(
        Diagnostic::new(
          "amount.range", location, "amount exceeds the portable safety limit", "at most 9000000000000000 minor units",
          source,
        ),
      )
    }
    result = result * 10L + digit
  }
  Ok(result)
}

///|
pub fn Amount::parse(
  source : String,
  currency : Currency,
) -> Result[Amount, Diagnostic] {
  if source.is_empty() || source == "+" || source == "-" {
    return Err(
      Diagnostic::new(
        "amount.syntax", "amount", "amount is missing decimal digits", "signed decimal",
        source,
      ),
    )
  }
  let negative = source[0] == '-'
  let positive = source[0] == '+'
  let unsigned = if negative || positive {
    source[1:].to_owned()
  } else {
    source
  }
  let pieces : Array[String] = unsigned
    .split(".")
    .map(fn(part) { part.to_owned() })
    .collect()
  if pieces.length() > 2 {
    return Err(
      Diagnostic::new(
        "amount.syntax", "amount", "amount contains more than one decimal point",
        "decimal amount", source,
      ),
    )
  }
  let whole = match parse_amount_digits(pieces[0], "amount.whole") {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let fraction = if pieces.length() == 2 { pieces[1] } else { "" }
  if fraction.length() > currency.precision {
    return Err(
      Diagnostic::new(
        "amount.precision",
        "amount.fraction",
        "amount has more fractional digits than the currency permits",
        "at most " + currency.precision.to_string() + " digits",
        fraction,
      ),
    )
  }
  let fraction_value = if fraction.is_empty() {
    0L
  } else {
    match parse_amount_digits(fraction, "amount.fraction") {
      Ok(value) => value
      Err(error) => return Err(error)
    }
  }
  let scale = power_of_ten(currency.precision)
  if whole > 9000000000000000L / scale {
    return Err(
      Diagnostic::new(
        "amount.range", "amount", "amount exceeds the portable safety limit", "at most 9000000000000000 minor units",
        source,
      ),
    )
  }
  let padding = power_of_ten(currency.precision - fraction.length())
  let magnitude = whole * scale + fraction_value * padding
  if magnitude > 9000000000000000L {
    return Err(
      Diagnostic::new(
        "amount.range", "amount", "amount exceeds the portable safety limit", "at most 9000000000000000 minor units",
        source,
      ),
    )
  }
  Ok({
    minor: if negative {
      -magnitude
    } else {
      magnitude
    },
    currency: currency.code,
  })
}

///|
fn pad_fraction(value : String, precision : Int) -> String {
  let output = StringBuilder::new()
  let mut index = value.length()
  while index < precision {
    output.write_char('0')
    index = index + 1
  }
  output.write_string(value)
  output.to_string()
}

///|
pub fn Amount::format(self : Amount, currency : Currency) -> String {
  let negative = self.minor < 0L
  let magnitude = if negative { -self.minor } else { self.minor }
  let scale = power_of_ten(currency.precision)
  let whole = magnitude / scale
  let fraction = magnitude % scale
  let sign = if negative { "-" } else { "" }
  if currency.precision == 0 {
    sign + whole.to_string()
  } else {
    sign +
    whole.to_string() +
    "." +
    pad_fraction(fraction.to_string(), currency.precision)
  }
}

///|
pub fn Amount::negated(self : Amount) -> Amount {
  { minor: -self.minor, currency: self.currency }
}

///|
pub fn Amount::is_zero(self : Amount) -> Bool {
  self.minor == 0L
}

///|
/// Add minor units while enforcing MoonLedger's portable aggregate bound.
pub fn add_minor_checked(
  left : Int64,
  right : Int64,
  location : String,
) -> Result[Int64, Diagnostic] {
  let limit = 9000000000000000L
  if (right > 0L && left > limit - right) ||
    (right < 0L && left < -limit - right) {
    Err(
      Diagnostic::new(
        "amount.aggregate.range",
        location,
        "aggregated amount exceeds the portable safety limit",
        "-9000000000000000..9000000000000000 minor units",
        left.to_string() + " + " + right.to_string(),
      ),
    )
  } else {
    Ok(left + right)
  }
}
