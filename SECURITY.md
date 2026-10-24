# Security policy

## Reporting a vulnerability

Please **do not** open a public issue, discussion or pull request for a security problem.

Report it privately through GitHub: on this repository, go to **Security → Report a vulnerability** (private vulnerability reporting).

Include which skill is affected, the commit you used, what Claude did, and the impact you expect. We aim to acknowledge reports within 7 days. This is a volunteer project, so fix times vary.

## Scope

- Skills in `skills/` (for example a skill that could lead Claude to expose a secret or run an unsafe command), the git hook and the CI configuration.
- Out of scope: the tools and services the skills describe. Report those to their vendors.

## Our own practices

- Skills never ask for, print or use secret values.
- Commits are checked locally for secrets and personal email addresses (`.githooks/`) and in CI with gitleaks.
