---
name: actions-oidc-migration
description: Plan the migration of GitHub Actions workflows from long-lived cloud credentials (AWS access keys, GCP service account JSON keys, Azure client secrets / `creds` JSON) to OIDC federation with tightly scoped trust conditions, a staged cutover, and retirement of the old keys. Use when the user shares workflow YAML that reads cloud keys from `secrets.*`, asks "how do I get rid of AWS_ACCESS_KEY_ID in CI", or wants keyless deploys. Not a general workflow security review, not for non-GitHub CI, and not for handling or rotating a key that has already leaked.
---

# GitHub Actions OIDC migration

Goal: every workflow that authenticates to AWS, GCP or Azure with a stored secret ends
up using a short-lived OIDC token, the cloud trust only admits the exact repo + ref or
environment that needs it, and the old static credential is disabled and then deleted.

You produce a plan and diffs. The owner runs cloud and `gh` commands. Never ask for,
print or copy secret values; work only with secret *names*.

## Inputs

- The repo's `.github/workflows/*.yml` (read them if checked out).
- Optional: `gh secret list` / `gh secret list --env NAME` output (names only).
- Unknowns (account IDs, project numbers, tenant IDs, role names) become placeholders
  such as `YOUR_AWS_ACCOUNT_ID` and go under "Needs owner input". Never invent them.

## Step 1: Inventory

For every job, record: workflow file, job, trigger(s), `environment:` if any, the cloud
login step, and which secrets it reads. Signals to look for:

- AWS: `aws-access-key-id` / `aws-secret-access-key` inputs, `AWS_ACCESS_KEY_ID` /
  `AWS_SECRET_ACCESS_KEY` env.
- GCP: `credentials_json` input of `google-github-actions/auth`, `GOOGLE_CREDENTIALS`,
  `GCP_SA_KEY`, key files written to disk then `gcloud auth activate-service-account`.
- Azure: `creds:` input of `azure/login`, `AZURE_CREDENTIALS`, `az login
  --service-principal -p ...`.
- Also note secrets used by non-login steps (Terraform providers, SDK env vars).

Mark each job as **migrate**, **skip** (with reason, e.g. the target does not support
OIDC), or **blocked** (needs an owner decision).

## Step 2: Decide the trust scope per job

The cloud trust condition is the security control. Pick the narrowest subject that still
lets the job run:

| Job runs on | Subject to trust |
|---|---|
| Deploy with `environment: prod` | the environment subject (recommended for anything that writes) |
| Push to one branch, no environment | the branch ref subject |
| Tag-triggered release | the tag subject, or add an environment to the job |
| `pull_request` | read-only role at most, never a role that can deploy or write |

Subject formats (GitHub OIDC reference):

- `repo:ORG/REPO:environment:ENV`, `repo:ORG/REPO:ref:refs/heads/BRANCH`,
  `repo:ORG/REPO:ref:refs/tags/TAG`, `repo:ORG/REPO:pull_request`.
- Repositories created after 2026-07-15, renamed/transferred after that date, or opted
  in, use the immutable form `repo:ORG@ORG_ID/REPO@REPO_ID:...`. Tell the owner to copy
  the exact `sub` from a test run (or check the repo's OIDC settings) rather than
  guessing the format. Mismatched subjects are the most common failure.
- If the org customized the subject (`include_claim_keys`), the default formats do not
  apply; ask for the template.

Rules:

- Never `repo:ORG/*` or `*` wildcards on a role that can write. Wildcards only for a
  read-only role, and say so.
- Each distinct privilege level gets its own role / service account / identity. Do not
  reuse the old key's broad permissions; start from what the job's steps actually call.
- For production, pair the environment subject with environment protection rules
  (required reviewers, deployment branch policy) as an owner settings step.

## Step 3: Cloud-side setup (owner runs)

**AWS**: IAM OIDC identity provider for `https://token.actions.githubusercontent.com`,
audience `sts.amazonaws.com` (thumbprint not needed). Role trust policy with
`StringEquals` on both `token.actions.githubusercontent.com:aud` = `sts.amazonaws.com`
and `token.actions.githubusercontent.com:sub` = the chosen subject. Use `StringLike`
only when a wildcard is truly required. Do not use `ForAllValues:` in Allow statements.

**GCP**: Workload Identity Pool + OIDC provider with issuer
`https://token.actions.githubusercontent.com/` (Google's pipeline guide uses the trailing slash, the auth action README does not; GitHub's token `iss` has none. Copy the form from the current Google guide and, if a run is rejected with an issuer mismatch, try the other). Map `google.subject=assertion.sub` plus
every claim used in a condition. Always set `--attribute-condition`; prefer numeric IDs
(`assertion.repository_owner_id`, `assertion.repository_id`) over names, which can be
re-registered. Then either Direct WIF (grant roles to the principal) or impersonation
(`service_account` input + `roles/iam.workloadIdentityUser` on the SA).

**Azure**: federated credential on the app registration or user-assigned managed
identity, audience `api://AzureADTokenExchange`, subject matching exactly
(case-sensitive) the `sub` shown under "Federated token details" in the run log.

## Step 4: Workflow diff

- Add `permissions: id-token: write` at the job level (plus `contents: read` if the job
  checks out code). Setting `permissions:` drops other defaults, so list every scope the
  job still needs.
- AWS: `aws-actions/configure-aws-credentials` with `role-to-assume` and `aws-region`;
  remove both key inputs.
- GCP: `google-github-actions/auth` with `workload_identity_provider`
  (`projects/NUMBER/locations/global/workloadIdentityPools/POOL/providers/PROVIDER`)
  and optionally `service_account`; remove `credentials_json`.
- Azure: `azure/login` with `client-id`, `tenant-id`, `subscription-id`; remove `creds`.
  These IDs are not secrets but may stay in `secrets.*` or move to `vars.*`.
- Keep the repo's existing action pinning style (SHA or tag). Do not invent SHAs; tell
  the owner to resolve them.
- Add a temporary identity check step (`aws sts get-caller-identity`, `gcloud auth list`,
  `az account show`) to confirm the new identity in the first run.

## Step 5: Cutover and retirement

1. Create the cloud trust and role first; a token with no matching trust is rejected.
2. Merge the workflow change; trigger one run per migrated job; confirm the identity
   check shows the new role, not the old user/key.
3. Before disabling the old key, check whether anything else uses it (AWS
   `aws iam get-access-key-last-used`, GCP key usage / Activity logs, Azure sign-in
   logs). Other consumers are a blocker, not a reason to keep the key in CI.
4. Disable rather than delete first (AWS `aws iam update-access-key --status Inactive`,
   GCP `gcloud iam service-accounts keys disable`) for an observation window the owner
   chooses.
5. Then delete the cloud key and the GitHub secret (`gh secret delete NAME`, including
   environment- and org-level copies).

## Output format

```
## OIDC migration plan: OWNER/REPO

### Inventory
| Workflow / job | Trigger | Cloud | Secrets used | Status |

### Trust design
- <job>: subject `<sub>`; role/identity `<name>`; permissions <minimal list>

### Owner setup (cloud)
<commands or JSON with placeholders>

### Workflow changes
<diff per file>

### Cutover checklist
- [ ] ...

### Needs owner input
- <question>
```

## Do not

- Request, echo or paste secret values, or suggest printing them to verify.
- Propose `repo:ORG/*`-style trust for write access, or trust `pull_request` for deploys.
- Copy the old key's permissions to the new role "to be safe".
- Delete keys before a successful OIDC run and a last-used check.
- Treat this as leak response: a key that was exposed must be revoked now, not migrated.
