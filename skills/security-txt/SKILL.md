---
name: security-txt
description: Write a new RFC 9116 security.txt file for a domain the user controls, or audit an existing one (fields, expiry, location, HTTPS, content type, signature) and return a corrected file plus deploy steps. Use when the user asks for a security.txt, a vulnerability-disclosure contact on a website, or "is my security.txt valid / expired". Not for a repository SECURITY.md (different file, different audience) and not for scanning third-party sites.
---

# security.txt (RFC 9116)

Goal: give security researchers one correct, current way to reach the owner of a web
property. A stale or wrong file is worse than none (RFC 9116 section 5.3), so expiry
and contact accuracy matter more than optional fields.

Source of truth: https://www.rfc-editor.org/rfc/rfc9116 . Cite section numbers when
you flag a problem.

## Inputs

- Domain(s) the user controls, and how the site is served (static host, nginx, CDN,
  framework).
- Reporting channel(s): a role mailbox or a web form. Use placeholders such as
  `mailto:security@YOUR_DOMAIN_HERE` until the owner supplies the real value.
  Never insert a personal address yourself, and never guess one.
- Optional: disclosure policy URL, OpenPGP key URL, acknowledgments page, languages.
- For an audit: the current file text, and, if the user can run it, the output of
  `curl -sSi https://DOMAIN/.well-known/security.txt` (headers plus body).

Only fetch files for domains the user says they control. Do not crawl other sites.

## Field rules (RFC 9116 section 2.5)

| Field | Required | Repeat | Rule |
|---|---|---|---|
| Contact | yes | yes | URI: `mailto:`, `tel:`, or `https://`. First one is preferred. |
| Expires | yes | no | RFC 3339 timestamp, e.g. `2027-10-24T00:00:00Z`. Should be under one year ahead. |
| Encryption | no | yes | URI where the key is fetched. Never paste the key itself. Web URIs `https://`. |
| Acknowledgments | no | yes | `https://` page thanking reporters. |
| Canonical | no | yes | `https://` URI(s) where this file lives. Recommended when signed. |
| Policy | no | yes | `https://` disclosure policy; describe scope there. |
| Hiring | no | yes | `https://` security job listings. |
| Preferred-Languages | no | no | Comma-separated RFC 5646 tags, e.g. `en, de`. Order is not priority. Absent means English. |

Syntax: `Field-Name: value` (colon, one space). Field names are case-insensitive.
Lines starting with `#` are comments. Lines end in LF or CRLF. Readers must ignore
unknown fields, so do not invent fields to carry extra information; use comments or
the policy page.

## Serving rules (RFC 9116 section 3)

- Path: `/.well-known/security.txt`. `/security.txt` may exist for legacy clients or
  redirect to the well-known path; if both exist, the well-known one wins.
- Must be served over HTTPS with `Content-Type: text/plain; charset=utf-8`.
- Applies only to the exact host it was fetched from, not subdomains or the parent
  domain. Every host that should advertise a contact needs its own file (the content
  can be identical; adjust `Canonical`).
- Optional OpenPGP cleartext signature (section 2.3). If signed, include `Canonical`
  so the signature binds the location.

## Procedure: new file

1. Collect inputs. Missing contact or policy: use placeholders and list them under
   "Needs owner input"; do not fabricate URLs.
2. Set `Expires` to a date the owner commits to review by (default: 12 months from
   today, never more). Put the review date in the owner's calendar, not just the file.
3. Order fields: Contact(s), Expires, Encryption, Acknowledgments, Preferred-Languages,
   Canonical, Policy, Hiring. Add a short `#` comment header naming the owner team
   (no personal names or emails).
4. Give hosting-specific deploy steps for their stack (examples below), then the
   verification commands.
5. If they want signing, give the commands (below) and remind them the file must be
   re-signed on every edit, including each Expires bump.

## Procedure: audit

Check, in this order, and report each as PASS / FAIL / WARN with the RFC section:

1. Reachable at `https://HOST/.well-known/security.txt` (not only `/security.txt`,
   not only over HTTP). Any redirect: note where it goes and whether that host is the
   owner's.
2. `Content-Type` is `text/plain` with `charset=utf-8`. (`text/html` usually means a
   SPA catch-all route is serving index.html: FAIL.)
3. Exactly one `Expires`, parseable, in the future. Past date: FAIL (stale). More
   than a year ahead: WARN.
4. At least one `Contact`, each a valid `mailto:`/`tel:`/`https:` URI. Plain email
   without `mailto:`: FAIL. `http://` web URIs: FAIL.
5. `Preferred-Languages` at most once; other single-use fields not repeated.
6. Key material pasted inline instead of an `Encryption` URI: FAIL.
7. Signed file: `Canonical` present and includes the URL being audited; ask the owner
   to run `gpg --verify` locally. If the fetched URL is not in any `Canonical`, the
   RFC says the content should not be trusted: FAIL.
8. Contact actually works: ask the owner to confirm the mailbox or form is monitored.
   You cannot verify this; never send test mail yourself.

Then output the corrected file and only the deploy changes needed.

## Deploy snippets (adapt to the repo's style)

- Static site / generic web root: put the file at `<webroot>/.well-known/security.txt`.
- Jekyll (incl. GitHub Pages with Jekyll): dotfiles are excluded by default, so add
  `include: [".well-known"]` to `_config.yml`.
- nginx, if the type is wrong:

  ```nginx
  location = /.well-known/security.txt {
      default_type text/plain;
      charset utf-8;
  }
  ```

- SPA / framework routers: make sure the static file is served before the catch-all
  route, then re-check the Content-Type.

## Signing (optional)

```sh
gpg --clearsign --local-user YOUR_KEY_ID_HERE --output security.txt security.txt.unsigned
gpg --verify security.txt
```

Publish the public key at the `Encryption` URL (or another https URL) so reporters
can fetch it. Never put private keys or passphrases in the repo or chat.

## Verify after deploy (owner runs)

```sh
curl -sSi https://HOST/.well-known/security.txt   # status, Content-Type, body
curl -sSI https://HOST/security.txt               # legacy path: absent, copy, or redirect
```

## Output format

```
## security.txt for HOST
### File
<file in a code block>
### Audit (if auditing)
- [FAIL] Expires 2025-01-01T00:00:00Z is in the past (RFC 9116 2.5.5)
### Deploy
<stack-specific steps>
### Verify
<commands>
### Needs owner input
- <placeholder to fill / decision>
### Maintenance
- Next review before <Expires date>; re-sign after each edit if signed.
```

## Do not

- Insert real email addresses, phone numbers, or names the user did not give for
  this purpose; use placeholders.
- Set Expires years ahead to "avoid maintenance".
- Claim a contact is working, or a signature valid, without the owner's check.
- Probe or report on sites the user does not control.
