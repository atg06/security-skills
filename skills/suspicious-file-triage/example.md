# Example: "scan_2026-10-25.pdf" received by email

Input from the user: "My colleague sent scan_2026-10-25.pdf, it looks odd. Is it safe?"
The file here is a benign stand-in: a 6-byte text file containing `hello\n`.

## What the assistant does (nothing is opened)

```
$ cp scan_2026-10-25.pdf triage/sample.bin
$ sha256sum triage/sample.bin
5891b5b522d5df086d0ff0b110fbd9d21bb4fc7163af34d08286a2e846f6be03  triage/sample.bin
$ file triage/sample.bin
triage/sample.bin: ASCII text
```

The `.pdf` name does not match the content (no `%PDF` header). Because the content
is plain text, the PE, Office and PDF checks do not apply; `strings` shows only
`hello`. Hash lookup (hash only, no upload): a trivial text file, not a known
malware sample. YARA with the user's own rules: no match.

## Triage note

| Field | Value |
|---|---|
| File | scan_2026-10-25.pdf, 6 bytes |
| sha256 | 5891b5b522d5df086d0ff0b110fbd9d21bb4fc7163af34d08286a2e846f6be03 |
| True type | ASCII text (extension says PDF: mismatch) |
| Source | Email from a colleague, 2026-10-25 |
| Checks run | sha256, file/magic, strings, hash lookup, YARA (own rules) |
| Findings | Extension/type mismatch; no executable content, no URLs |
| IOCs | none |
| Verdict | No findings (suspicious only because of the mismatch) |
| Confidence | High for this file; low that the email itself is genuine |
| Action | Do not forward. Ask the colleague on another channel what they meant to send, and whether their account is compromised |
| Not checked | Email headers and the sender's account |
