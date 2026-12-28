# Teacher badge

The person's side of the Teacher badge (story S1-E2-11; board Onboarding 2.5, step 3 for adults). Since S1-E2-34 (Robert, 28 Dec 2026: "No, contract first") the school signs an agreement before a teacher gets the badge, so Settings shows no form. The two forms stay in the code behind one switch, `openTeacherCheckWays.ts`. The badge shows as "Teacher" on the profile. Class spaces (S1-E8-11) will ask for it.

- `api/teacherBadge.ts`: `my_teacher_check()`, the school email link (`POST /api/teacher-check/link`, `server/teacher-check.ts`, which emails the link and keeps only the domain), `confirm_teacher_email(token)` and the proof (prepared without location data, uploaded to the private `teacher-proofs` bucket under a random name, then `submit_teacher_proof()`).
- `hooks/useMyTeacherCheck.ts`: the badge and both ways; `hooks/useTeacherEmailConfirm.ts`: opening the link, once per token.
- Setup no longer asks "Are you a teacher?" (BUGS, Robert, 12 Dec 2026; the onboarding step 3 for adults, `TeacherStep`, is gone): the badge is asked for only in Settings › Teacher badge.
- `components/TeacherBadgeSection.tsx`: Settings › Teacher badge (`#teacher-badge`, where the notifications link).
- `openTeacherCheckWays.ts`: which forms Settings offers, today none. Add `'proof'` or `'school_email'` to open one again, and change the texts that say the school signs first on the same day (migration `…_s1_e2_34_school_signs_first.sql` lists them).
- `components/TeacherBadgePanel.tsx`: `TeacherBadgeStatus` (the badge, a waiting request, a reason), then `SchoolSignsFirst` (the agreement and a link to Contact us) while no form is open, else `TeacherBadgeForm` (`WayPicker`, `SchoolEmailWay` or `ProofWay`) and `SentNote`.
- `components/TeacherConfirmPage.tsx` (`/teacher-check/confirm#<token>`): the emailed link, signed in or not: the lilac joining band (board H15, NEWLOOK-11) with a card whose heading names the outcome, with `TeacherConfirmSteps` ("What happens next") while a moderator still has to check (G8e).
- `registerTeacherBadgeTranslations.ts`: the folder's own text (`src/locales/<language>/teacherBadge.json`, `useTeacherBadgeTranslation()`), moved out of the account namespace in FOOTER-SEO-1 so it travels with these screens instead of every page's first download.
- `components/TeacherBadgePill.tsx`: "Teacher" (sage) or "Teacher badge · pending" (gold), also on the writer's profile.

The staff side is `src/features/staff/components/schools/`. The database side is the `…_s1_e2_11_teacher_badge.sql` migration (supabase/README.md, "The Teacher badge"); a .edu.ro address gives the badge at once, anything else waits for staff.
