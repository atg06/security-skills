# Example: a supplier asks about "your new bank details"

Input from the user (the Microsoft 365 admin of a 15-person firm): "A supplier
called to ask why we emailed them new bank details. Nobody here sent that. It
came from our bookkeeper's mailbox. What do I do?" All names, domains, IPs and
numbers below are made up (example.com, example.net, documentation IP range).

## What the assistant does first

- States the ground rules: act as tenant admin from a clean device, keep
  evidence before deleting, do not mail the new password, treat the mailbox
  content as untrusted.
- Tells the user to start `payment-change-verification` for any pending
  payments today, and to warn the supplier by phone that the mail was fake.
- Symptom check: a mail the user did not send is enough to proceed.

## Steps run and what came back

```
2. Cut access
   10:05 account disabled (Entra admin center, Account enabled cleared)
   10:06 Revoke sessions
   10:20 password reset to a new unique value, given to the user in person
         two app passwords found and deleted

3. Persistence
   MFA methods: Authenticator on user's phone (known) + phone number
                +1 555 0100 (unknown) -> removed
   App consents: "Mail Sorter Pro" with Mail.ReadWrite, consented 3 days ago,
                 user does not know it -> consent revoked, app noted
   Admin roles: none
   Get-Mailbox ... | Format-List Forwarding*Address,DeliverTo*
       ForwardingSmtpAddress : (empty)    ForwardingAddress : (empty)
   Get-InboxRule -Mailbox bookkeeper@example.com -IncludeHidden | Format-List ...
       Name : .     Enabled : True
       SubjectOrBodyContainsWords : invoice;payment;bank
       MoveToFolder : RSS Subscriptions   MarkAsRead : True
       ForwardTo : (empty)
```

The rule was exported to `rules.csv` with the README command of
`inbox-rule-audit` and checked offline:

```
$ inbox-rule-audit --internal-domain example.com --no-origin --file rules.csv
HIGH   IRA005 rule #1: moves mail to the rarely checked folder "RSS Subscriptions" and marks it read; attackers hide replies and warnings this way
MEDIUM IRA006 rule #1: matches watch words (invoice, payment, bank) and hides that mail; attackers use such rules to hide payment, invoice and security-warning mail
MEDIUM IRA007 rule #1: rule name is empty, one character or only punctuation; malicious rules often use names like "." or ";"
inbox-rule-audit: 3 finding(s): 1 high, 2 medium, 0 low, 0 info (1 rule(s))
```

Rule kept in the CSV as evidence, then `Disable-InboxRule`, and after the
review `Remove-InboxRule`.

## Investigation

- Sign-in logs: successful sign-ins from 203.0.113.50 (country and ISP never
  seen for this user) starting three days ago, one hour after a "shared
  document" mail; the app consent was made from the same IP.
- Audit log: `New-InboxRule` from that IP the same day.
- Message trace / Sent Items: 41 mails to suppliers and customers with
  "updated remittance details" over two days. All 41 recipients warned by
  phone or from another known address. No other account shows that IP.

## Restore

Account enabled again at 15:30 after the review; not on Restricted entities.
Outbound spam policy changed from "Automatic - System-controlled" to
"Off - Forwarding is disabled" (no business need for external auto-forwarding).

## Incident note (output)

```
Incident: bookkeeper mailbox takeover (BEC)          Date: 2026-10-20
Reported by: supplier phone call 09:50; handled by: admin (initials AB)
Mailbox: bookkeeper (internal ID only in shared copy)
Symptoms: fake bank-detail mails sent; hidden inbox rule
Actions: disabled 10:05, sessions revoked 10:06, password reset 10:20,
  2 app passwords deleted, unknown MFA phone removed, app "Mail Sorter Pro"
  consent revoked, rule "." (invoice/payment/bank -> RSS Subscriptions,
  mark read) exported, disabled, removed; no forwarding found
Cause (likely): password entered on a fake "shared document" page 3 days ago
Attacker activity: sign-ins from 203.0.113.50; 41 phishing mails to contacts
Contacts warned: 41/41 by phone or known address
Payments affected: none paid; 2 pending invoices verified by callback
Restored: 15:30; tenant forwarding set to Off
Open: report to the bank/police if any recipient paid; train staff on
  fake login pages; review other mailboxes for rules named "." weekly
```
