---
name: leaked-secret-response
description: Walk the user through responding to a credential (API key, token, password, private key) that was committed to a git repository or pasted somewhere public. Produces an ordered response checklist (revoke/rotate first, then exposure review, optional history rewrite, cleanup of copies) and a short incident note. Use when the user says a secret was committed, pushed, leaked, or flagged by secret scanning. Not for scanning a repo for secrets in general, and never for using or testing a leaked credential.
---

# Leaked secret response

Goal: make the leaked credential useless first, then deal with the history. Rewriting
history does not make a secret safe: GitHub states that after a rewrite and force push
the commits "may still be accessible elsewhere" (clones, forks, cached views, pull
requests). Source: GitHub Docs, "Removing sensitive data from a repository".

## Rules for the agent

- Never ask for, print or store the secret value. Refer to it as `LEAKED_SECRET`, by
  provider, type and the commit/file where it appears. If the user pastes it, do not
  repeat it; tell them to rotate it.
- Never try the credential to "check if it still works". Revoking is the check
  (the provider's dashboard shows revoked state).
- Do not run history-rewriting or force-push commands yourself. Give the commands;
  the owner runs them after confirming a backup exists.

## Inputs

- Provider and credential type (cloud key, GitHub token, DB password, signing key).
- Where it leaked: repo, branch, commit(s), file, public or private repo, any forks.
- When it was committed and pushed, and whether the repo was ever public.
- Who can rotate it (the owner, or another team).

## Procedure

1. **Revoke or rotate now.** Issue a new credential, deploy it, then revoke the old
   one at the provider. GitHub's guidance: once the secret is invalid it cannot be
   used for access, and history rewriting is then optional. If rotation breaks a
   service, plan the order (new secret live, then revoke) but do not delay revoking.
2. **Scope the exposure.** Use the provider's audit logs for use of the old credential
   between commit time and revocation: unknown IPs, new resources, new keys or users
   created with it. Anything it could create (new tokens, IAM users, deploy keys)
   must be reviewed and revoked too. Treat any unexplained use as a security incident
   and escalate to the owner.
3. **Decide on history rewrite.** Optional after step 1 for a private repo. Reasonable
   when the repo is public, or the secret also exposes personal data. If yes, give the
   owner these steps from GitHub's documentation:
   - Use `git-filter-repo` 2.47 or later, which has the `--sensitive-data-removal`
     flag, on a fresh clone. Take a backup first.
   - Force-push the rewritten history. `refs/pull/` refs are read-only on GitHub and
     fail to push; branch protection may need to be lifted temporarily and restored.
   - Contact GitHub Support to remove cached views and references in pull requests.
   - Tell collaborators to re-clone or rebase, not merge old branches (a merge can
     reintroduce the tainted commits).
   - Forks keep the commit. Ask fork owners to clean up or delete the fork.
4. **Close the alert.** If GitHub secret scanning raised an alert, close it only after
   rotation, with the matching resolution reason, and note the date.
5. **Prevent a repeat.** Suggest one or two, not a list: push protection (public
   repos) or a pre-commit scanner; move the value to an environment variable or a
   secrets store; a `.gitignore` entry for the env file.
6. **Write the incident note** (template below). Keep facts and times; no blame.

## Output format

```
# Leaked secret: <provider> <type>, <repo>
Status: rotated | revoked | pending
Timeline (UTC): committed <t>, pushed <t>, detected <t>, revoked <t>
Exposure: <public/private, forks, how long>
Unauthorized use found: yes | no | not checked (why)
Actions: [x] revoked [x] audit log reviewed [ ] history rewritten [ ] forks asked
Follow-ups: <owner> <action> <date>
```

## Do not

- Claim the secret is "removed" or "safe" because the commit was deleted or squashed.
- Suggest `git push --force` on shared branches without the owner's say-so.
- Include the secret, even partly, in the note, an issue, a PR or a chat message.

See `example.md` for a worked case.
