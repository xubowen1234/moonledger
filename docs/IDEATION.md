# Project Direction and Originality

MoonLedger was selected after comparing three candidates against every entry in the
MoonBit Hackathon Builder project registry on 2026-08-14.

| Candidate | Domain and core loop | Closest reserved entry | Overlap assessment | Decision |
| --- | --- | --- | --- | --- |
| MoonLedger | Parse double-entry journals, validate postings, and derive balances and financial reports | MoonSPDX (policy audit) | Only generic parsing/reporting practices overlap; users, data, rules, algorithms, and acceptance flow differ | Selected |
| MoonHex | Parse Intel HEX records, verify checksums, and materialize sparse firmware address spaces | MoonShard (byte processing) | Byte-oriented input is shared, but record addressing and firmware image validation are distinct | Rejected in favor of broader reusable accounting workflow |
| MoonAnsi | Parse ANSI terminal style streams and render deterministic plain/HTML output | MoonRedact (text spans) | Both scan text spans, though semantics and outputs differ; visual rendering has a narrower acceptance story | Rejected |

The selected fingerprint has no high semantic overlap on three or more dimensions
with MoonBench, MoonContract, MoonRecur, MoonPatch, MoonShard, MoonDag, MoonSPDX,
or MoonRedact. It does not benchmark code, validate HTTP contracts, expand calendar
recurrences, apply diffs, chunk content, analyze dependency graphs, interpret SPDX
expressions, or discover/redact sensitive text.

MoonLedger is an original MoonBit implementation. It is not a port.
