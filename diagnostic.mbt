///|
/// A stable input, validation, or query failure.
pub(all) struct Diagnostic {
  code : String
  location : String
  message : String
  expected : String
  actual : String
} derive(Eq, @debug.Debug)

///|
pub fn Diagnostic::new(
  code : String,
  location : String,
  message : String,
  expected : String,
  actual : String,
) -> Diagnostic {
  { code, location, message, expected, actual }
}

///|
pub fn Diagnostic::to_text(self : Diagnostic) -> String {
  self.code +
  " at " +
  self.location +
  ": " +
  self.message +
  " (expected " +
  self.expected +
  ", got " +
  self.actual +
  ")"
}

///|
pub fn Diagnostic::with_location(
  self : Diagnostic,
  location : String,
) -> Diagnostic {
  { ..self, location, }
}

///|
pub fn line_location(line : Int) -> String {
  "line[" + line.to_string() + "]"
}
