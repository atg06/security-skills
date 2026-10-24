---
name: scorecard-remediation
description: Turn OpenSSF Scorecard results for a repository you maintain into a prioritized, minimal remediation plan with concrete file changes and repo-setting changes. Use when the user shares `scorecard` JSON/text output, a Scorecard badge score they want to raise, or asks "how do I fix my Scorecard findings". Not for vetting third-party dependencies before adoption, and not a generic CI security review.
---

# Scorecard remediation

Goal: convert Scorecard output into the smallest set of real security improvements,
ordered by risk, with each fix either a ready-to-apply diff or an exact settings change.
Raising the number is a side effect. Never recommend changes that only game a check.

## Inputs

Preferred: `scorecard --repo=github.com/OWNER/REPO --format=json --show-details`
(or the SARIF/JSON from `ossf/scorecard-action`). Also accept pasted text output.
If the repo is checked out locally, read the files the `details` lines point to.

Ask for nothing else up front. If a check needs facts you cannot see (admin settings,
release process), list it under "Needs owner input" instead of guessing.

## Step 1: Parse and bucket

For each entry in `checks[]` read `name`, `score`, `reason`, `details`.

- `score` 10: skip.
- `score` -1: inconclusive (often missing token scope, e.g. Branch-Protection and
  Webhooks need an admin-scoped token; Code-Review is inconclusive on bot-only history).
  Report as "Not measured", say why, do not treat as a failure.
- 0 to 9: candidate finding. Keep the `Warn:` detail lines; they hold file:line locations.

## Step 2: Classify each failing check

Put every candidate in exactly one bucket:

1. **Repo-file fix**: solvable by a commit (workflows, config files, SECURITY.md).
2. **Settings fix**: needs a maintainer to change GitHub settings (rulesets, webhooks).
3. **Process/long-term**: Fuzzing, CII-Best-Practices, Signed-Releases, SBOM, Packaging,
   Contributors. Give a short first step, no diff unless trivial.
4. **Not applicable / accept**: say why (e.g. Packaging for an app that is never
   published, Maintained for a deliberately finished library, Fuzzing for a docs repo).
   Accepting a low score with a reason is a valid outcome.

## Step 3: Prioritize

Order by Scorecard risk, then effort:

- Critical: Dangerous-Workflow, Webhooks
- High: Token-Permissions, Branch-Protection, Code-Review, Vulnerabilities,
  Binary-Artifacts, Dependency-Update-Tool, Signed-Releases
- Medium: Pinned-Dependencies, SAST, Security-Policy, SBOM, Fuzzing, Packaging
- Low: License, CI-Tests, CII-Best-Practices, Contributors

Within a level, cheapest fix first. Dangerous-Workflow always goes first even if
it is the only fix the user applies.

## Step 4: Write the fix for each repo-file finding

Rules for fixes:

- **Dangerous-Workflow**: move untrusted `${{ github.event.* }}` values (titles, bodies,
  branch names, comments) into `env:` and reference them as shell variables. For
  `pull_request_target` / `workflow_run` that check out PR code, switch to `pull_request`
  or remove the checkout of the head ref. Explain the concrete abuse path in one line.
- **Token-Permissions**: add top-level `permissions: contents: read` (or `{}`), then grant
  the minimum write scope per job that needs it. Check each job's steps to decide which
  scopes are really used; do not hand out `write-all`.
- **Pinned-Dependencies**: pin actions to a full 40-char commit SHA with the tag as a
  comment (`uses: actions/checkout@<sha> # v4.2.2`). Do not invent SHAs: tell the user
  to resolve them (`gh api repos/OWNER/ACTION/commits/TAG --jq .sha`) or to let
  Dependabot/Renovate pin them. For `pip install`/`npm install` in scripts, prefer
  lockfiles and `npm ci` / `pip install --require-hashes`. For Dockerfiles, pin base
  images by digest.
- **Dependency-Update-Tool**: add `.github/dependabot.yml` covering only ecosystems that
  exist in the repo (look for lockfiles/manifests), plus `github-actions`.
- **SAST**: add CodeQL (or the language-appropriate tool already in use) on
  `pull_request` and `push` to the default branch, with least-privilege permissions.
- **Security-Policy**: add `SECURITY.md` with supported versions, a private reporting
  channel (GitHub private vulnerability reporting or a placeholder like
  `security@YOUR_DOMAIN_HERE`), and expected response time. Never insert a real
  personal email.
- **Binary-Artifacts**: list the files; propose removal plus a build step, or explain
  why each must stay (e.g. Gradle wrapper jar validated by `gradle/actions/wrapper-validation`).
- **Vulnerabilities**: name each OSV ID and the package; propose the smallest version bump
  that fixes it. If not exploitable here, propose an ignore entry with a written reason
  (e.g. `osv-scanner.toml` `[[IgnoredVulns]]` with `reason`), never a silent ignore.
- **License**: ask which license; do not choose one for the user.

Each fix must be minimal, match existing file style (indentation, naming, quoting),
and touch nothing unrelated.

## Step 5: Settings fixes

Give exact click paths or `gh` commands as text for the owner to run. Do not run them.
For Branch-Protection / Code-Review: a ruleset on the default branch that blocks force
push and deletion, requires a PR with at least one approval, and requires status checks.
For Webhooks: configure a secret on each webhook (value comes from the owner, shown as
`YOUR_WEBHOOK_SECRET_HERE`).

## Output format

```
## Scorecard remediation: OWNER/REPO (score X.X, Scorecard vN, commit abc1234)

### Fix now (repo files)
1. <Check> (<risk>, score N): <one-line problem with file:line>
   Why it matters: <one line, concrete>
   Change: <diff block>

### Fix now (settings, owner action)
- <Check>: <exact steps>

### Later (process)
- <Check>: <first concrete step>

### Accepted / not applicable
- <Check>: <reason>

### Not measured (-1)
- <Check>: <reason and how to measure it>

### Needs owner input
- <question>
```

Close with expected checks affected, not a promised score; Scorecard weights and
thresholds change between versions.

## Do not

- Run Scorecard against repos the user does not own or maintain to "compare".
- Fabricate commit SHAs, versions, or OSV IDs.
- Add placeholder fuzz targets, empty SBOMs, or dummy tests just to pass a check.
- Include tokens, emails or other secrets in any output.
