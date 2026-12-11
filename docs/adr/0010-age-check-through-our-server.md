# ADR 0010: The Yoti age check goes through our server, and only the result is kept

- **Date:** 5 November 2026
- **Status:** Proposed by the builder (ACCOUNTS-2a, S1-E2-08a). Runs against a stand-in until GO-LIVE sets `YOTI=real`.

## Decision
A signed-in person checks their age on Yoti's hosted page. Our server talks to Yoti; the browser only follows links, and the database keeps only the result, its date and its method.

- **Start, as the person.** "Continue with Yoti" calls `POST /api/age-check/start` with the person's own sign-in. Our server asks the database which line to check (`my_age_check()`: 18 when the year of birth says 18 or over, otherwise 13), creates a Yoti session with our API key and SDK ID (Cloudflare secrets only) and a random `reference_id` that is never stored, and links the session to the person through `begin_age_check()`, signed with `AGE_CHECK_SECRET`. The browser gets only the session ID, the SDK ID and the page to open (criterion 1).
- **Both methods on Yoti's page.** The session allows facial age estimation and an ID document, nothing else (criterion 2). The person chooses on Yoti's page, so our page explains both rather than asking.
- **The result comes from Yoti, signed.** Yoti notifies `/api/age-check/webhook`. Our server checks Yoti's RSA-PSS SHA-256 signature over the raw body with Yoti's public key, refusing anything unsigned before doing anything else, then fetches the session's result from Yoti itself (criterion 4). It stores it through `record_age_check_result()`, which a visitor may call but which only acts on a payload signed with the Vault secret `age_check_secret` (the same value as `AGE_CHECK_SECRET`). No service key is used (CLAUDE.md rule 2).
- **Only three things are kept.** `age_check_result`, `age_checked_at` and `age_check_method` on the profile (criterion 5; CLAUDE.md rule 5). Never a photo, a document or an estimated age. The `age_check_sessions` row is deleted when the result arrives; an abandoned one is replaced by the next start or removed by the hourly `purge-expired-age-check-sessions` job after 30 minutes (criterion 11).
- **The return page reads, never writes.** Yoti sends the person back to `/age-check/return`, which reads `my_age_check()` every 2 seconds until the result is stored, then says what happened. Nothing in its address counts as a result.
- **A "13 or over" result with an adult year** is offered the ID document route to an "18 or over" result (criterion 6).
- **A stand-in until there is a Yoti contract.** While `YOTI` isn't `"real"`, `/api/age-check/stub/check` is our own page with "Pass with a selfie", "Pass with an ID document", "Fail" and "Cancel". Its notifications are signed with a fixed stand-in key that the real service never accepts, and its pages answer 404 in real mode.

## Why
- Yoti's API key must never reach a browser, and the result must never be something a browser can claim; a Pages Function with a Vault-checked signature is the pattern the picture check and Canva already use.
- Fetching the result from Yoti, instead of trusting the notification's body, means a replayed or forged notification can't change anyone's age.
- The stand-in lets the whole road be built and tested end to end before the company and the Yoti contract exist (architecture 1.7.8).

## Open points kept out of the code (CLAUDE.md rule 13)
- The age buffer at the 13 line and whether Yoti also checks the 16 line (story S1-E2-08): Yoti-side settings, left unset.
- Yoti's price and contract (Q55 and question 4a).
- How staff verify an age by hand (story S1-E2-08): part 08b records only the outcome and the reason the person reads; the method is for Robert and the lawyer.

## Consequences
- The stand-in lets anyone pass. It must never be on where minors can join: GO-LIVE sets `YOTI=real` before `adults_only` goes off.
- GO-LIVE: sign Yoti's contract and data processing agreement, set `YOTI=real`, `YOTI_API_KEY`, `YOTI_SDK_ID`, `YOTI_NOTIFICATION_PUBLIC_KEY` and `AGE_CHECK_SECRET` in Cloudflare and the same `AGE_CHECK_SECRET` in Vault as `age_check_secret`, register `/api/age-check/webhook` as the notification address, and add Yoti to the privacy notice and the record of processing.
- Part 08b keeps one row per finished check (`age_check_attempts`: the line, the outcome and the method, for 6 months) so a moderator deciding a manual check sees what Yoti said, and a manual request (`manual_age_checks`) with the decision and its reason. Who decided is only in the audit log, so the person never sees a staff name.
- An account still waiting 14 days after sign-up, with no manual check open, loses its personal data every night (`erase_unchecked_accounts()`): the profile is marked deleted, the year and month of birth, pen name, bio and birthday are erased, the email is replaced and the login is shut. Deleting the row itself waits for the account deletion story (S1-E13-05), because other tables point to profiles.
- Yoti's addresses, request fields, signature header and salt length were written from Yoti's documentation and must be checked against it, in Yoti's sandbox, before go-live.

## Didit replaces Yoti (DIDIT-1, 11 Dec 2026)
- **What Robert decided (11 Dec 2026, 11:18 to 11:34 UTC).** Every member gives a full date of birth. Only in the countries of the `age_check_countries` setting (the UK, Australia and Brazil) does a face age estimation by Didit then test whether that date is believable; face only, no ID document, until revenue allows more. Two Didit workflows: "Age check: face only, 13+ (UK, AU, BR)" for the UK and Brazil and "Age check: face only, 16+ (AU)" for Australia, where sign-up is blocked under 16.
- **Same road, another service.** `AGE_CHECK_SERVICE=didit` makes `/api/age-check/…` use `server/age-check/didit.ts`. `my_age_check()` names `face_minimum_age` (13, or 16 in Australia, from `face_check_minimum_age()`), so the server starts the matching workflow. Didit signs each webhook with HMAC-SHA256 over the raw body (`X-Signature`) and an `X-Timestamp` no older than five minutes; the result is then fetched from Didit's decision endpoint.
- **The database decides, not Didit.** The server passes Didit's estimate once, signed (`face|<session>|<age>`), to `record_face_age_check()`. It works the age out again from the date of birth and judges with `face_age_check_result()`: a face under the country's line fails; an adult date passes as 18 or over when the face looks `age_check_adult_face_age` (18) or over, otherwise as 13 or over when the face is at most `age_check_face_margin` (3) years younger; an under-18 date passes when face and date are at most 3 years apart. The estimate is never stored or logged (CLAUDE.md rule 5).
- **A mismatch never closes the account.** It stays read-only, and `open_age_proof_ticket()` opens a manual age check and a support ticket whose automatic message (canned reply "Age check: proof of age") asks for proof of age and says how the document is handled under the GDPR. The upload itself, the guardian route and the 30-day purge are DIDIT-1b.
- **The gate asks only where it must.** Once `date_of_birth_rules` is on, `account_state()` waits for an age check only in the `age_check_countries`; elsewhere the date of birth is enough.
- **GO-LIVE.** Didit's DPA signed and Didit named in the Privacy notice; `AGE_CHECK_SERVICE=didit`, `DIDIT_API_KEY`, `DIDIT_WEBHOOK_SECRET`, `DIDIT_WORKFLOW_ID` (`c087840e-64c0-41a4-9988-93c00dddd35a`) and `DIDIT_WORKFLOW_ID_16` (`3dbb8572-7d18-4a61-8180-4e63f476fbe1`) in Cloudflare; `/api/age-check/webhook` as the webhook destination in Didit's console; then `didit_live` on. The sandbox app's workflows are `0b8f0714-e0d7-483a-b407-e400ee0253b5` (13+) and `0af5eeda-a787-4914-b685-bf25d3973404` (16+).
