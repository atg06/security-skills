# Example: scorecard-remediation

## Input

User: "Our Scorecard badge is 4.1. Here's the output, what should we fix?"
(Repo `example-org/tiny-cli` is checked out locally; JSON trimmed to relevant fields.)

```json
{
  "repo": { "name": "github.com/example-org/tiny-cli", "commit": "3f9c2e1" },
  "scorecard": { "version": "v5.1.1" },
  "score": 4.1,
  "checks": [
    { "name": "Dangerous-Workflow", "score": 0,
      "reason": "dangerous workflow patterns detected",
      "details": ["Warn: script injection with untrusted input ' github.event.pull_request.title ': .github/workflows/label.yml:14"] },
    { "name": "Token-Permissions", "score": 0,
      "reason": "detected GitHub workflow tokens with excessive permissions",
      "details": ["Warn: no topLevel permission defined: .github/workflows/ci.yml:1",
                  "Warn: no topLevel permission defined: .github/workflows/label.yml:1"] },
    { "name": "Pinned-Dependencies", "score": 3,
      "reason": "dependency not pinned by hash detected -- score normalized to 3",
      "details": ["Warn: GitHub-owned GitHubAction not pinned by hash: .github/workflows/ci.yml:12",
                  "Warn: GitHub-owned GitHubAction not pinned by hash: .github/workflows/ci.yml:14"] },
    { "name": "Security-Policy", "score": 0, "reason": "security policy file not detected", "details": [] },
    { "name": "Branch-Protection", "score": -1, "reason": "internal error: some github tokens can't read classic branch protection rules", "details": [] },
    { "name": "Fuzzing", "score": 0, "reason": "project is not fuzzed", "details": [] },
    { "name": "Packaging", "score": -1, "reason": "packaging workflow not detected", "details": [] },
    { "name": "License", "score": 10, "reason": "license file detected", "details": [] }
  ]
}
```

`.github/workflows/label.yml` (lines 1-16):

```yaml
name: label
on:
  pull_request:
    types: [opened, edited]
jobs:
  label:
    runs-on: ubuntu-latest
    steps:
      - name: Tag docs PRs
        env:
          GH_TOKEN: ${{ github.token }}
        run: |
          echo "Checking title"
          if [[ "${{ github.event.pull_request.title }}" == docs:* ]]; then
            gh pr edit ${{ github.event.pull_request.number }} --add-label docs
          fi
```

## Expected output

## Scorecard remediation: example-org/tiny-cli (score 4.1, Scorecard v5.1.1, commit 3f9c2e1)

### Fix now (repo files)

1. **Dangerous-Workflow** (critical, score 0): PR title interpolated into a shell script,
   `.github/workflows/label.yml:14`.
   Why it matters: a PR titled `docs:" ]]; curl ... ; [[ "` runs arbitrary shell in your runner.
   Change:
   ```diff
         - name: Tag docs PRs
           env:
             GH_TOKEN: ${{ github.token }}
   +         PR_TITLE: ${{ github.event.pull_request.title }}
   +         PR_NUMBER: ${{ github.event.pull_request.number }}
           run: |
             echo "Checking title"
   -         if [[ "${{ github.event.pull_request.title }}" == docs:* ]]; then
   -           gh pr edit ${{ github.event.pull_request.number }} --add-label docs
   +         if [[ "$PR_TITLE" == docs:* ]]; then
   +           gh pr edit "$PR_NUMBER" --add-label docs
             fi
   ```
   Note: on `pull_request` from forks the token is read-only, so labelling will fail for
   fork PRs. If you need that, use the `actions/labeler` action rather than switching to
   `pull_request_target` with a script.

2. **Token-Permissions** (high, score 0): no top-level `permissions` in `ci.yml` and `label.yml`.
   Change (`ci.yml`, only runs tests):
   ```diff
    name: ci
    on: [push, pull_request]
   +permissions:
   +  contents: read
   ```
   Change (`label.yml`, job edits PR labels):
   ```diff
    name: label
    on:
      pull_request:
        types: [opened, edited]
   +permissions: {}
    jobs:
      label:
        runs-on: ubuntu-latest
   +    permissions:
   +      pull-requests: write
   ```

3. **Pinned-Dependencies** (medium, score 3): actions pinned by tag, `ci.yml:12` and `ci.yml:14`.
   Change, after resolving each SHA yourself:
   ```diff
   -      - uses: actions/checkout@v4
   +      - uses: actions/checkout@<FULL_40_CHAR_SHA> # v4.x.y
   ```
   Get the SHA: `gh api repos/actions/checkout/commits/v4 --jq .sha` (repeat for line 14).
   Or add the `github-actions` ecosystem to Dependabot and let it keep pins current.

4. **Security-Policy** (medium, score 0): no `SECURITY.md`.
   Change: add `SECURITY.md`:
   ```markdown
   # Security Policy

   ## Supported versions
   Only the latest release receives security fixes.

   ## Reporting a vulnerability
   Please use GitHub private vulnerability reporting (Security tab > "Report a vulnerability").
   Do not open public issues for security problems.
   We aim to acknowledge reports within 5 working days.
   ```
   Also enable private vulnerability reporting in Settings > Code security.

### Fix now (settings, owner action)
- None measured. See Branch-Protection under "Not measured".

### Later (process)
- **Fuzzing**: tiny-cli parses user-supplied config files; a first target for the
  config parser via ClusterFuzzLite would be worthwhile. Not urgent.

### Accepted / not applicable
- **Packaging** (-1): tiny-cli is distributed as source only; no packaging workflow
  exists. Revisit if you start publishing releases.

### Not measured (-1)
- **Branch-Protection**: the token could not read branch protection. Re-run Scorecard
  with a token that has admin read on the repo (set as an Actions secret, e.g.
  `SCORECARD_TOKEN`), or check manually: Settings > Rules > Rulesets on `main` should
  block force pushes and deletion, require a PR with 1 approval, and require the `ci` check.

### Needs owner input
- Should fork PRs get auto-labelled? This decides between the env-var fix above and
  moving to `actions/labeler`.

Expected effect: Dangerous-Workflow, Token-Permissions, Pinned-Dependencies and
Security-Policy should all improve on the next run. The exact score depends on the
Scorecard version.
