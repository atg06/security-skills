# Contributing

Thanks for helping. This project collects Claude skills for defensive security work.

## Before you start

- Open an issue with the **Skill idea** form first, so we can agree on the scope (blank issues are turned off).
- Security problems go through private vulnerability reporting, never a public issue. See [SECURITY.md](SECURITY.md).
- Everyone taking part follows our [Code of Conduct](CODE_OF_CONDUCT.md) (Contributor Covenant 2.1). Report conduct problems privately, as described there.
- Defensive use only. No skills whose main use is attacking systems without permission.
- Never include secrets, tokens or personal data, even fake-looking ones. Use placeholders like `YOUR_API_KEY_HERE` and addresses at `example.com`.

## Setup

```sh
git clone https://github.com/atg06/security-skills.git
cd security-skills
git config core.hooksPath .githooks   # secret check on commit; email check on push (needs ../config-audit-tools)
```

## Adding a skill (`skills/<name>/`)

- `SKILL.md` with frontmatter `name` (same as the folder) and a `description` that says clearly when to use it, plus an `example.md`.
- One skill, one job, about 150 lines at most.
- Check claims against primary sources and mark anything you could not verify.
- Add a row to the table in `README.md` and an entry in `CHANGELOG.md`.
- Run `sh tests/check-skills.sh` before opening a PR.

## Pull requests

- One skill or one change per PR, with what, why, and how you checked it (the prompt you tried and what you verified by hand).
- No secrets or personal data anywhere. Use the GitHub noreply email for commits.

## Good first issues

1. `scorecard-remediation`: run `scorecard --repo=github.com/OWNER/REPO --format=json --show-details` on a repository you own and compare the real output with the skill's JSON notes.
2. `security-txt`: try the nginx snippet on a server you own (or a local nginx in a container) and report whether the location and `Content-Type` work as written.
3. `leaked-secret-response`: check the `git filter-repo --sensitive-data-removal` arguments and the secret-scanning alert resolution names against current GitHub docs.
