# security-skills

Claude skills for everyday defensive security work. Each skill is one `SKILL.md` that tells Claude how to do one job well, plus a worked `example.md`.

| Skill | Use it to |
|-------|-----------|
| [scorecard-remediation](skills/scorecard-remediation/) | Turn OpenSSF Scorecard results into a prioritized fix plan |
| [actions-oidc-migration](skills/actions-oidc-migration/) | Move GitHub Actions from stored AWS/GCP/Azure keys to OIDC |
| [security-txt](skills/security-txt/) | Write or audit an RFC 9116 `security.txt` |
| [leaked-secret-response](skills/leaked-secret-response/) | Respond to a leaked credential: rotate first, scope exposure, optional history rewrite, incident note |
| [suspicious-file-triage](skills/suspicious-file-triage/) | Static, never-execute triage of a suspicious file: hash, real type, hash-only lookup, strings, PE/Office/PDF checks, YARA, triage note |
| [phishing-email-triage](skills/phishing-email-triage/) | Safely triage a reported suspicious email: raw headers, SPF/DKIM/DMARC alignment, lookalike domains, defanged URLs, actions, triage note |
| [payment-change-verification](skills/payment-change-verification/) | Verify a "new bank details" or urgent payment request before paying: red flags, callback to a known number, dual approval, first hours if money was sent, verification record |
| [compromised-mailbox-response](skills/compromised-mailbox-response/) | Take back a hijacked Microsoft 365 mailbox in the right order: cut access, remove MFA methods/apps/roles/forwarding/hidden inbox rules, keep evidence, check logs, restore, incident note |

## Install

Copy the skill folders you want into your Claude Code skills directory:

```sh
git clone https://github.com/atg06/security-skills.git
mkdir -p ~/.claude/skills
cp -r security-skills/skills/security-txt ~/.claude/skills/
```

> **Install only from this GitHub repository.** We do not publish this anywhere else (no npm or PyPI account); a copy elsewhere is not ours.

All skills at once: `cp -r security-skills/skills/* ~/.claude/skills/`. Or into one project only: `.claude/skills/` inside that project. Read a skill before installing it; skills are instructions that Claude will follow.

## Quality rules

- One skill, one job, about 150 lines at most.
- Claims are checked against primary sources (official docs, RFCs, source code). Anything that could not be verified is marked in the skill.
- Skills never ask for, print or use secrets.

`sh tests/check-skills.sh` checks the format; CI runs it and a gitleaks secret scan.

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md). Report security problems privately, see [SECURITY.md](SECURITY.md).

Apache-2.0 licensed, see [LICENSE](LICENSE).

Previously released under MIT; since 2026-12-17 licensed under Apache-2.0.
