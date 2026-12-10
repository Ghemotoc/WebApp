# Finish account

The Finish account page (`/finish-account`, noindex; DOB-1b, board H17): after logging in, a member whose account still owes the full date of birth (members who joined with a year before the date-of-birth rules) or the email confirmation sees one calm page with two numbered parts. Reading stays open; posting stays closed (`is_active_member()`) until both are done. Everything here waits for the `date_of_birth_rules` flag, which the new-look switch-over turns on.

- `api/finishAccount.ts`: `my_finish_account()` (what is owed), `set_my_birth_date()` (once; staff correct it later with `admin_set_birth_date()`), and Supabase Auth's resend for the confirmation email.
- `hooks/useMyFinishAccount.ts`: the answer (read only while the flag is on) and the two writes; `isFinishOwed()`.
- `hooks/useFinishBirthDateForm.ts`: the three boxes, the same date checks as sign-up, and the save's refusals in words.
- `components/FinishAccountPage.tsx`: the route; signed out it goes to Log in, with nothing owed it goes on to `?next=`.
- `components/FinishAccountCard.tsx`: the heading (two things or one), the parts (`FinishStep`, `FinishEmailStep`, the sign-up's `DateOfBirthField`), Save and Keep reading.
- `components/FinishAccountNotice.tsx`: shown by `AccountNotices`; sends the member to the page once per log-in (per browser tab, `lib/finishAccountVisit.ts`), then shows "Finish the account to post" on every page.
- `lib/sentAgo.ts`: "2 minutes ago" in the page language.

The database side is `supabase/migrations/20270205101017_dob1_birth_date.sql` (pgTAP 486).
