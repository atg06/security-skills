# Example: supplier "new bank details" two days before a due invoice

Input from the user: "Our cleaning supplier emailed that they changed banks and
attached a letter with new details. Invoice 2291 (EUR 8,400) is due Friday and
they ask us to use the new account. Can I just update it?" All names, domains
and numbers below are made up (example.com / example.net).

## What the assistant asks for and reads

```
From: "Brightway Accounts" <accounts@brightway-cleaning.example.com>
Reply-To: accounts@brightway-cleaning.example.net
Subject: RE: Invoice 2291 - updated remittance details
Body: "...we have moved to a new bank, please make all future payments,
including invoice 2291, to the account in the attached letter. Our old account
is under audit so please do not use it. Kindly confirm today as our accounts
team closes the month..."
Attachment: New_Bank_Letter.pdf (not opened)
```

## Findings

- Red flags: bank change right before a due payment; "confirm today"; old
  account "under audit" (pushes you away from the known account); Reply-To on
  `.example.net` while From is on `.example.com`; it is a reply in an existing
  thread, so the supplier's mailbox may be compromised.
- The attachment was not opened (hand to `suspicious-file-triage` if needed).
- Header check via `phishing-email-triage`: optional here; even a clean result
  would not prove the bank change.

## Verification steps taken

1. Payment of invoice 2291 put on hold; email kept, nothing deleted.
2. Contact taken from the supplier file created at onboarding (signed contract,
   2024): main office number, contact person "R. Okafor". Not from the email.
3. Called the main office number. Asked: "Did you send us new bank details?"
   Answer: no change of bank; they had received an unusual login alert last
   week. They asked us to pay the account on file.
4. Told the supplier their mailbox may be compromised and suggested they tell
   their IT. Told our IT/security.
5. Second approver reviewed the call note and agreed: pay invoice 2291 to the
   existing account after the supplier re-confirms the invoice amount by phone.
6. Reported the attempt through our national fraud-reporting channel, with no
   loss (the user is in Ireland: An Garda Siochana; NCSC Ireland informed).

## Verification record

| Field | Value |
|---|---|
| Date | 2026-10-25 |
| Requester / channel | "Brightway Accounts", email reply in invoice thread |
| Payee / amount | Brightway Cleaning, EUR 8,400, invoice 2291 |
| Old / new account | old ending 4410 / new ending 9037 (foreign bank) |
| Red flags | bank change before due date, urgency, "old account under audit", Reply-To on other domain |
| Callback contact | main office number from 2024 contract (supplier file) |
| Person reached | R. Okafor, accounts |
| Result | Supplier sent no change; likely compromised supplier mailbox |
| Second approver | J. Silva (finance lead) |
| Decision | Do not use new details; pay existing account after amount re-confirmed |
| Reports | Garda report reference GA-EXAMPLE-0001; NCSC Ireland notified |
| Evidence kept | original email with headers, PDF unopened, call note |
| Not checked | the PDF contents; whether other customers of the supplier got the same mail |

## If the payment had already gone out

The assistant would instead say: call your bank's fraud line now (number from
the bank card or app), ask them to stop or recall the transfer and what letter
they need, report to the police or national fraud channel (in the US: ic3.gov),
tell IT and the supplier, keep all emails and call logs.
