# Example: actions-oidc-migration

## Input

User: "Get rid of the AWS keys in our deploy workflow." Repo `example-org/web`
(created 2024, no OIDC opt-in). `gh secret list` shows `AWS_ACCESS_KEY_ID`,
`AWS_SECRET_ACCESS_KEY`, `NPM_TOKEN`.

`.github/workflows/deploy.yml`:

```yaml
name: deploy
on:
  push:
    branches: [main]
  pull_request:
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: npm ci && npm test
  deploy:
    if: github.ref == 'refs/heads/main'
    needs: test
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
          aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
          aws-region: eu-central-1
      - run: npm ci && npm run build
      - run: aws s3 sync dist/ s3://example-web-prod --delete
      - run: aws cloudfront create-invalidation --distribution-id E123EXAMPLE --paths "/*"
```

## Expected output

## OIDC migration plan: example-org/web

### Inventory
| Workflow / job | Trigger | Cloud | Secrets used | Status |
|---|---|---|---|---|
| deploy.yml / test | push, pull_request | none | none | skip (no cloud access) |
| deploy.yml / deploy | push to main | AWS | AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY | migrate |

`NPM_TOKEN` is not used by this workflow; out of scope (and not a cloud credential).

### Trust design
- deploy: add `environment: production` to the job and trust subject
  `repo:example-org/web:environment:production`. Deploys write to prod, so an
  environment with required reviewers and a `main`-only deployment branch policy is
  safer than a bare branch subject. Confirm the exact `sub` from the first run.
- Role `gh-web-deploy`, permissions limited to what the steps call:
  `s3:ListBucket` on `arn:aws:s3:::example-web-prod`; `s3:PutObject`, `s3:DeleteObject`
  on `arn:aws:s3:::example-web-prod/*` (needed by `sync --delete`);
  `cloudfront:CreateInvalidation` on the distribution
  `arn:aws:cloudfront::YOUR_AWS_ACCOUNT_ID:distribution/E123EXAMPLE`.
  Do not copy the old IAM user's policies.

### Owner setup (cloud)
1. IAM > Identity providers: add OpenID Connect provider
   `https://token.actions.githubusercontent.com`, audience `sts.amazonaws.com`
   (skip if it already exists in the account).
2. Create role `gh-web-deploy` with this trust policy:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Federated": "arn:aws:iam::YOUR_AWS_ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com" },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {
        "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
        "token.actions.githubusercontent.com:sub": "repo:example-org/web:environment:production"
      }
    }
  }]
}
```

3. Attach an inline policy with the permissions listed above.
4. GitHub > Settings > Environments: create `production`, add required reviewers,
   limit deployment branches to `main`.

### Workflow changes

```diff
   deploy:
     if: github.ref == 'refs/heads/main'
     needs: test
     runs-on: ubuntu-latest
+    environment: production
+    permissions:
+      id-token: write
+      contents: read
     steps:
       - uses: actions/checkout@v4
-      - uses: aws-actions/configure-aws-credentials@v4
+      - uses: aws-actions/configure-aws-credentials@vN  # owner: use current major, keep repo's pinning style
         with:
-          aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
-          aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
+          role-to-assume: arn:aws:iam::YOUR_AWS_ACCOUNT_ID:role/gh-web-deploy
           aws-region: eu-central-1
+      - run: aws sts get-caller-identity  # temporary: remove after first good run
       - run: npm ci && npm run build
```

### Cutover checklist
- [ ] Provider, role, policy and `production` environment created (before merging).
- [ ] Merge; approve the first deploy; `get-caller-identity` shows
      `assumed-role/gh-web-deploy/...`, not the old IAM user.
- [ ] If AssumeRole fails, copy the `sub` from the error/run log into the trust policy.
- [ ] `aws iam get-access-key-last-used --access-key-id <key id from IAM console>`:
      confirm no use outside this workflow.
- [ ] `aws iam update-access-key --user-name <old user> --access-key-id <id> --status Inactive`;
      observe for the agreed window.
- [ ] Delete the access key (and the IAM user if it has no other purpose).
- [ ] `gh secret delete AWS_ACCESS_KEY_ID` and `gh secret delete AWS_SECRET_ACCESS_KEY`
      (check environment- and org-level copies too).
- [ ] Remove the temporary identity step.

### Needs owner input
- AWS account ID, and whether an OIDC provider already exists in the account.
- Who should be required reviewers on `production`.
- Does anything other than this workflow use the old IAM user's key?
