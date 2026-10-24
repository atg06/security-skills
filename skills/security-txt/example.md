# Example: security-txt (audit)

## Input

User: "Is our security.txt still OK? Site is a React SPA behind nginx on
www.example.org; we also run api.example.org." They paste:

```
$ curl -sSi https://www.example.org/.well-known/security.txt
HTTP/2 200
content-type: text/html
...
<!doctype html><html><head><title>Example</title>...
```

```
$ curl -sSi https://www.example.org/security.txt
HTTP/2 200
content-type: text/plain

Contact: security@example.org
Contact: http://example.org/report
Expires: 2025-06-30T00:00:00Z
Expires: 2030-01-01T00:00:00Z
Encryption: -----BEGIN PGP PUBLIC KEY BLOCK----- ...
Preferred-Languages: en
Preferred-Languages: tr
```

They confirm the role mailbox `security@example.org` is monitored and the report
form now lives at `https://example.org/security/report`. Today is 2026-10-24.

## Expected output

## security.txt for www.example.org

### Audit
- [FAIL] `/.well-known/security.txt` returns the SPA's index.html (`text/html`); the
  well-known path is the one that counts (RFC 9116 section 3).
- [WARN] `/security.txt` exists only at the legacy path; keep it as a copy or a
  redirect once the well-known path works.
- [FAIL] `Contact: security@example.org` lacks the `mailto:` scheme (2.5.3).
- [FAIL] `Contact: http://...` must be `https://` (2.5.3).
- [FAIL] `Expires` appears twice; it must appear once (2.5.5). The first value is in
  the past (stale); the second is over a year ahead.
- [FAIL] `Encryption` holds the key itself; it must be a URI to the key (2.5.4).
- [FAIL] `Preferred-Languages` appears twice; merge into one field (2.5.8).
- [WARN] api.example.org is not covered: a file applies only to the host it was
  fetched from (3.1).

### File

```
# Security contact for example.org web properties.
# Maintained by the platform security team. Review before Expires.
Contact: mailto:security@example.org
Contact: https://example.org/security/report
Expires: 2027-10-24T00:00:00Z
Encryption: https://example.org/.well-known/pgp-key.txt
Preferred-Languages: en, tr
Canonical: https://www.example.org/.well-known/security.txt
Policy: https://example.org/security/policy
```

### Deploy
1. Add the file as `public/.well-known/security.txt` (the SPA's static dir) and
   publish the public key at `public/.well-known/pgp-key.txt`.
2. In the nginx server block for www.example.org, serve it before the SPA fallback:

   ```nginx
   location = /.well-known/security.txt {
       default_type text/plain;
       charset utf-8;
       try_files $uri =404;
   }
   location = /security.txt {
       return 301 /.well-known/security.txt;
   }
   ```
3. Repeat for api.example.org with `Canonical: https://api.example.org/.well-known/security.txt`.

### Verify
```sh
curl -sSi https://www.example.org/.well-known/security.txt   # 200, text/plain; charset=utf-8
curl -sSI https://www.example.org/security.txt               # 301 to the well-known path
curl -sSi https://api.example.org/.well-known/security.txt
```

### Needs owner input
- Does `https://example.org/security/policy` exist? If not, remove `Policy` or publish it.
- Should the file be signed? If yes, sign after every edit (see SKILL.md, Signing).

### Maintenance
- Next review before 2027-10-24; bump `Expires` and re-check both contacts then.
