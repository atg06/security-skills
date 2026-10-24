# Example: "Urgent: payroll update" reported by a colleague

Input from the user: "Got this mail from our CEO asking me to update my payroll
details via a link. Looks odd. What do I do?" All names, domains and headers
below are made up (example.com / example.net).

## Raw headers the assistant reads (nothing is clicked)

```
Return-Path: <bounce@mailer.example.net>
Received: from mx.example.com (mx.example.com [192.0.2.10])
        by inbox.example.com; Sun, 25 Oct 2026 08:02:11 +0000
Received: from mailer.example.net (mailer.example.net [198.51.100.7])
        by mx.example.com; Sun, 25 Oct 2026 08:02:09 +0000
Authentication-Results: mx.example.com;
        spf=pass smtp.mailfrom=mailer.example.net;
        dkim=pass header.d=mailer.example.net;
        dmarc=fail header.from=example.com
From: "Dana Rivera (CEO)" <dana.rivera@example.com>
Reply-To: dana.rivera.office@example.net
Subject: Urgent: payroll update needed today
```

## Findings

- Authentication: SPF and DKIM pass, but only for `mailer.example.net`, which is
  not the visible From domain `example.com`. DMARC fails: not aligned. The mail
  was not authenticated as `example.com`.
- Identity: From says `example.com`, Reply-To goes to `example.net`, the
  envelope sender is `mailer.example.net`. Three domains for one "CEO" mail.
- Received: top hop is our own gateway; the lower hop `198.51.100.7` is a bulk
  mailer, not our CEO's mail system.
- Link (hover, not clicked): text shows `https://payroll.example.com`, real
  target is `hxxps://payroll-example[.]example[.]net/login`. Mismatch.
- Cues: authority (CEO), urgency ("today"), credential request, secrecy.
- Attachments: none.

## Triage note

| Field | Value |
|---|---|
| Reported by | A colleague, 2026-10-25 |
| Subject | Urgent: payroll update needed today |
| Sender | From dana.rivera@example.com; Reply-To dana.rivera.office@example.net; Return-Path bounce@mailer.example.net |
| Authentication | spf pass (mailer.example.net), dkim pass (mailer.example.net), dmarc fail (example.com, not aligned) |
| URLs | hxxps://payroll-example[.]example[.]net/login (text claimed payroll.example.com) |
| Attachments | none |
| Verdict | Likely phishing, confidence high |
| Actions | Reported with the button, mail deleted, example.net sender and domain blocked, colleagues warned with the defanged link, IT asked to search other mailboxes |
| Colleague acted? | Did not click. If they had entered a password: change it from a clean device, revoke sessions, enable MFA, tell IT |
| Not checked | Domain registration age, whether other staff received it (asked IT), page content (not visited) |
