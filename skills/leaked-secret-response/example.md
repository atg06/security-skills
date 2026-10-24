# Example

## Input

> I committed a cloud access key in `config/deploy.env` to my public repo `acme/site`
> two days ago (commit abc1234) and pushed to main. GitHub sent me a secret scanning
> alert. What do I do? (I did not paste the key, and shouldn't.)

## Expected output

Do these in order. The first step matters most.

1. **Revoke now.** Create a new key, deploy it where it is used, then deactivate and
   delete the old key in the provider console. Do not test the old key.
2. **Check use.** Open the provider's audit log for the last 2 days and filter on that
   key. Look for unknown source IPs, new users/keys/roles it created, new compute
   resources. Delete anything you did not create. Report anything unexpected to me.
3. **History.** The repo is public, so the commit may already be cloned or cached.
   Rotation covers you; rewriting is optional but reasonable. On a fresh backed-up
   clone: `git filter-repo --sensitive-data-removal ...` (needs git-filter-repo 2.47+;
   check its documentation for the exact arguments), then force-push, then contact
   GitHub Support about cached views and pull requests. Ask anyone with a clone or fork
   to re-clone.
4. **Close the alert** after step 1, noting the revoke date.
5. **Prevent:** enable push protection on this repo and read the key from an
   environment variable instead of `config/deploy.env`.

Incident note:

```
# Leaked secret: cloud access key, acme/site
Status: revoked
Timeline (UTC): committed T0, pushed T0+1m, detected T0+2d, revoked T0+2d+20m
Exposure: public repo, ~2 days, forks: unknown
Unauthorized use found: not checked yet (audit log review pending)
Actions: [x] revoked [ ] audit log reviewed [ ] history rewritten [ ] forks asked
Follow-ups: owner, review audit log, today
```
