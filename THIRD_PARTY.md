# Third-Party Attribution

## Runtime and Build Dependencies

- MoonBit language, core libraries, compiler, and build tool: MoonBit project,
  Apache-2.0. https://www.moonbitlang.com/
- `moonbitlang/x` version `0.4.49`: MoonBit community extension library,
  Apache-2.0. MoonLedger imports `moonbitlang/x/sys` for process exit codes and
  `moonbitlang/x/fs` for explicit UTF-8 journal file input in the executable
  adapter.

## GitHub Actions

- `actions/checkout@v5`, MIT License.

## Originality

All MoonLedger source, tests, journal examples, and documentation are original for
this project. No third-party accounting datasets, source ports, images, generated
assets, or copied algorithms are included. Gregorian date validation and
double-entry accounting rules are standard domain knowledge rather than borrowed
code.
