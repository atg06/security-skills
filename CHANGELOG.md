# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-05

First release. The skills were first developed in a larger repository and moved here on 2026-10-24.

### Added

- `suspicious-file-triage`: static, never-execute triage of a suspicious file
  (hash, real type, hash-only lookup, strings, PE/Office/PDF checks, YARA,
  triage note).
- `phishing-email-triage`: safe triage of a reported email (raw headers,
  SPF/DKIM/DMARC alignment, lookalike domains, defanged URLs, actions, triage
  note).
- `payment-change-verification`: defensive procedure for bank-detail changes
  and urgent payment requests (BEC, invoice redirection, vishing): hold,
  out-of-band callback, dual approval, recall and reporting if money was sent.
  Based on NCSC Ireland BEC guidance and FBI IC3 PSAs and brochure.
- `compromised-mailbox-response`: ordered response to a taken-over Microsoft 365
  mailbox (disable or reset, revoke sessions, remove MFA methods, app consents,
  roles, forwarding and hidden inbox rules, logs, restore, incident note).
  Based on Microsoft Learn guidance; pairs with `inbox-rule-audit` in
  config-audit-tools.
- `scorecard-remediation`: turn OpenSSF Scorecard results into a prioritized
  fix plan. JSON fields checked against Scorecard source.
- `actions-oidc-migration`: move GitHub Actions from stored AWS/GCP/Azure keys
  to OIDC. GCP names and commands checked against Google and GitHub docs.
- `security-txt`: write or audit an RFC 9116 `security.txt`.
- `leaked-secret-response`: ordered response to a leaked credential, based on
  GitHub's "Removing sensitive data from a repository" docs.
- `tests/check-skills.sh` (format, and every skill listed in the README),
  CI (format check, gitleaks), git hook, skill-idea and bug report issue forms.

[Unreleased]: https://github.com/atg06/security-skills/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/atg06/security-skills/releases/tag/v0.1.0
