# Contributing

Use a focused branch and keep each commit tied to a real behavior or documentation
milestone. New behavior must preserve deterministic output and stable diagnostics.

Before opening a change, run:

```bash
moon fmt --check
moon check --target wasm-gc --deny-warn
moon check --target wasm --deny-warn
moon check --target js --deny-warn
moon check --target native --deny-warn
moon test --target wasm-gc
moon test --target wasm
moon test --target js
```

Run native tests when a C compiler is installed. Add positive, negative, boundary,
and cross-currency cases proportional to the change. Update `docs/FORMAT.md` for
syntax or diagnostic changes and regenerate interfaces with `moon info` after a
public API change.

Do not submit real financial records, secrets, private personal information,
license-incompatible code, or generated filler.

