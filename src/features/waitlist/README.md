# Waitlist

The waiting list (bundle WAITLIST-1, story S1-E2-24; Robert, 6 Nov 2026, 17:27 UTC). While the `waitlist` flag is on, someone who signs up without an invite code joins the list instead of the app: the same sign-up form asks "write, read or both" and a separate news opt-in (`src/features/auth/components/WaitlistFields.tsx`), the confirmation email says "You're on the list" (`server/send-email.ts`), and once confirmed they see the holding page until staff let them in. An invite code still skips the queue, except from a country that isn't open yet: there the person waits with their country until it opens, and staff can't let them in before then or under that country's minimum age (MARKETS-2b, S1-E11-32; migration `…_markets2b_waitlist_closed_markets.sql`, test `357-waitlist-closed-markets.test.sql`).

- `components/WaitlistGate.tsx`: inside `AppLayout`, shows `WaitlistHoldingPage` instead of the page while the person waits; sign-in, legal, help, Contact us, support and Settings stay open.
- `components/WaitlistHoldingPage.tsx`: "You're on the list", then `WaitlistProfileSteps`, a link to Settings and Log out.
- `components/WaitlistProfileSteps.tsx`: "Get your profile ready" as a three-step wizard, every step optional (CALM-9, board H08; `StepWizard`): their answer (`WaitlistInterestPicker`), the avatar builder and what they like (the Settings sections, reused with `isInsideStep`). "Done" on the last step folds every step to its summary.
- The founding member mark on a writer's profile is drawn by the people feature's `ProfileBand` (NEWLOOK-6) from `profiles.founding_member_since`, set for everyone who joins while the list is on, invited or not.
- `hooks/useMyWaitlist.ts`, `api/waitlist.ts`: `my_waitlist()` and `set_my_waitlist_interest()`.
- `api/staffWaitlist.ts`: the staff calls used by Staff › Waitlist (`admin_waitlist()`, `admin_admit_from_waitlist()`, `admin_admit_waitlist_wave()`), apart because every page loads the file above (S1-E1-29).
- Staff › Waitlist itself lives with the admin site: `src/features/staff/components/waitlist/` and `src/features/staff/hooks/useStaffWaitlist.ts`.
- The database side: `supabase/migrations/…_waitlist1_02_waitlist.sql` (`waitlist_entries`, `account_state()` 'waitlisted', the "You're in" notice and email). Tests: `supabase/tests/database/310-waitlist.test.sql`, `api/waitlist.test.ts`, `e2e/waitlist-1.spec.ts`.
