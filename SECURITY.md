# Security Policy

## Supported Version

Security fixes target the latest `0.1.x` release and the default branch.

## Reporting

Do not include real account numbers, credentials, personal data, or production
journals in a public issue. Report a minimal synthetic reproduction to the
repository maintainer through GitHub. If disclosure itself would expose sensitive
data, first request a private reporting channel without attaching that data.

## Security Boundaries

MoonLedger parses untrusted text with explicit size and count limits. It performs
no network access, filesystem access, dynamic code execution, credential handling,
or encryption. Redaction and secret discovery are outside project scope. Users are
responsible for storage access controls and backups around any journal content.

The project is an accounting validation tool, not a security control or financial
advice system.

