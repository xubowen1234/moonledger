///|
/// A validated proleptic Gregorian date.
pub(all) struct Date {
  year : Int
  month : Int
  day : Int
} derive(Eq, Hash, @debug.Debug)

///|
pub fn is_leap_year(year : Int) -> Bool {
  year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
}

///|
pub fn days_in_month(year : Int, month : Int) -> Int {
  match month {
    1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
    4 | 6 | 9 | 11 => 30
    2 => if is_leap_year(year) { 29 } else { 28 }
    _ => 0
  }
}

///|
fn parse_date_digits(
  value : StringView,
  location : String,
) -> Result[Int, Diagnostic] {
  let mut result = 0
  for char in value {
    if !is_ascii_digit(char) {
      return Err(
        Diagnostic::new(
          "date.syntax",
          location,
          "date component must contain only ASCII digits",
          "decimal digits",
          value.to_owned(),
        ),
      )
    }
    result = result * 10 + char.to_int() - '0'.to_int()
  }
  Ok(result)
}

///|
pub fn Date::make(
  year : Int,
  month : Int,
  day : Int,
) -> Result[Date, Diagnostic] {
  if year < 1 || year > 9999 {
    return Err(
      Diagnostic::new(
        "date.year.range",
        "date.year",
        "year is outside the supported range",
        "1..9999",
        year.to_string(),
      ),
    )
  }
  if month < 1 || month > 12 {
    return Err(
      Diagnostic::new(
        "date.month.range",
        "date.month",
        "month is outside the Gregorian range",
        "1..12",
        month.to_string(),
      ),
    )
  }
  let last = days_in_month(year, month)
  if day < 1 || day > last {
    return Err(
      Diagnostic::new(
        "date.day.range",
        "date.day",
        "day does not exist in the selected month",
        "1.." + last.to_string(),
        day.to_string(),
      ),
    )
  }
  Ok({ year, month, day })
}

///|
pub fn Date::parse(value : String) -> Result[Date, Diagnostic] {
  if value.length() != 10 || value[4] != '-' || value[7] != '-' {
    return Err(
      Diagnostic::new(
        "date.syntax", "date", "date must use ISO calendar form", "YYYY-MM-DD", value,
      ),
    )
  }
  let year = match parse_date_digits(value[:4], "date.year") {
    Ok(number) => number
    Err(error) => return Err(error)
  }
  let month = match parse_date_digits(value[5:7], "date.month") {
    Ok(number) => number
    Err(error) => return Err(error)
  }
  let day = match parse_date_digits(value[8:10], "date.day") {
    Ok(number) => number
    Err(error) => return Err(error)
  }
  Date::make(year, month, day)
}

///|
fn pad_two(value : Int) -> String {
  if value < 10 {
    "0" + value.to_string()
  } else {
    value.to_string()
  }
}

///|
fn pad_four(value : Int) -> String {
  if value < 10 {
    "000" + value.to_string()
  } else if value < 100 {
    "00" + value.to_string()
  } else if value < 1000 {
    "0" + value.to_string()
  } else {
    value.to_string()
  }
}

///|
pub fn Date::to_iso(self : Date) -> String {
  pad_four(self.year) + "-" + pad_two(self.month) + "-" + pad_two(self.day)
}

///|
pub fn Date::compare(self : Date, other : Date) -> Int {
  if self.year != other.year {
    self.year - other.year
  } else if self.month != other.month {
    self.month - other.month
  } else {
    self.day - other.day
  }
}

///|
pub fn Date::is_before(self : Date, other : Date) -> Bool {
  self.compare(other) < 0
}

///|
pub fn Date::is_after(self : Date, other : Date) -> Bool {
  self.compare(other) > 0
}

///|
pub fn Date::in_closed_range(self : Date, start : Date, end : Date) -> Bool {
  self.compare(start) >= 0 && self.compare(end) <= 0
}
