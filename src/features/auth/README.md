# Auth

Who is signed in, signing up, confirming the email, logging in and out, and password resets. Started by S1-E14-01; built by S1-E2-01, S1-E2-02, S1-E2-05 and S1-E2-09.

- `hooks/useSession.ts`: follows the signed-in person through Supabase Auth; answers their user ID (for data caches only, never shown on screen) and whether the first answer has arrived. Without Supabase settings it answers "signed out".

Sign-up (S1-E2-01):

- `components/SignUpPage.tsx`: `/sign-up` and `/join/<code>` (board 2.1): the hero and the card. While `invite_only` is on and there is no working invite, the card shows `InviteGate` (off since OPEN-SIGNUP, Robert, 2 Dec 2026: a code is optional, a working one is still used and a dead one is dropped with a note); once sent, `CheckYourEmail`, and the band says "Check the email." (board H08, NEWLOOK-11); otherwise the steps and `SignUpForm`. `hooks/useInviteGateForm.ts` keeps the gate's code field: an empty code gets its own error, and after a code that didn't work the field keeps it, takes the focus and shows why (S1-E2-QA).
- `components/SignUpForm.tsx` with `PasswordFields`, `DateOfBirthField` and `TermsCheckbox`; `hooks/useSignUpForm.ts` holds the answers and runs the checks.
- `hooks/usePressWhenReady.ts`: a press on "Join free" before the Terms and the age rules have loaded waits for them and goes on by itself, once (S1-E2-35).
- `components/ConfirmEmailPage.tsx`: `/auth/confirm`, where the confirmation and log-in emails land, drawn in the shared `AuthCard` on the lilac band (board H03, NEWLOOK-11); a used link offers "Sign up again".
- `components/AccountLinks.tsx`: the top bar's "Join for free" while signed out.
- `api/signUp.ts` (Supabase Auth), `api/invites.ts` (`check_invite()`), `lib/passwordLeak.ts` (the leaked-password check, ADR 0003), `lib/monthNames.ts`.
- The database side is one trigger (ADR 0002); see `supabase/README.md`, "Sign-up".

Year of birth (S1-E2-02):

- `components/DateOfBirthField.tsx` (DOB-1, boards H01d, H01e, H17): the full date of birth as Day, Month and Year boxes with the 24 px "i" ("Ratings use it to show stories for the age") and the "false date closes the account" line; `components/SignUpBirthDate.tsx` adds the sign-up's own lines (the parent step, the age check) and the inline "Sorry, you can't create an account right now." alert.
- `components/AgeRefusal.tsx`: the full refusal (under 13, or under 18 while `adults_only` is on); the answers are cleared and nothing is sent.
- The rules are in `src/lib/birthDate.ts` (DOB-1: the exact age from the full date of birth), and the database applies the same ones (`sign_up_birth_date()`, `sign_up_age_outcome_for_age()`).

Logging in (S1-E2-05):

- `components/SignInPage.tsx` with `SignInForm`, `PasswordInput` (Show / Hide) and `SignInMessage`: `/sign-in` (board 2.2). `hooks/useSignInForm.ts` holds the answers.
- `components/ForgotPasswordPage.tsx` (`/forgot-password`, `hooks/useResetRequest.ts`, `SendProblem`) and `ResetPasswordPage.tsx` with `NewPasswordForm` (`/reset-password`, `hooks/useNewPasswordForm.ts`). `AuthCard` is the page all three share: since NEWLOOK-11 (boards H03, H06 and H07) it is the lilac `JoinBand` with a two-line title and a lead at the left and the card (h2 heading and a quieter line) at the right. Since NEWLOOK-11 the sign-up page sits in a `JoinBand` and has no steps or "what next" rows; since the join layout of 12 Dec 2026 (boards H01d, H05) Join and Log in use the centred band with `JoinHeroWithBubbles` on Join (bubbles placed by measuring the title, so they never cover a word), one password field and `TermsLine` (no tick-box) above "Join free". The provider row says "or join with" and, under it, that the date of birth is still asked (join page fixes, 12 Dec 2026). `components/SignInRedirect.tsx` sends a signed-out visitor from a members-only page (Write, New story, the editor, Manage chapters, Story settings, chapter comments, Settings, account setup) to `/sign-in?next=<that page>`, built by `signInPathFor()` in `lib/nextPath.ts`; the Library keeps its own join prompt.
- `components/AccountMenu.tsx`: the top bar's account button: your name and @username (opens your public profile), Edit profile (Settings › Profile), Settings and Log out (NAV-1); `AccountLinks` shows "Log in" and "Join for free" while signed out.
- `api/signIn.ts` (log in with the pause, log-in and reset links, new password, log out), `api/sessions.ts` (`list_my_sessions()`, `end_my_session()`), `lib/emailHash.ts`, `lib/deviceName.ts`.
- Settings › Signed-in devices lives in `src/features/account/` (`SignedInDevicesSection`, `DeviceRow`, `hooks/useMySessions.ts`).

Country from the connection (S1-E2-10):

- `hooks/useSignUpMarket.ts` with `api/signupContext.ts`: the country and its signed token from `/api/signup-context` (`functions/api/signup-context.ts`, `server/signup-context.ts`). Every country may sign up (Robert, 30 Nov 2026; MARKETS-3), so there is no "not open" page. For Canada and the US the answer also carries the province or state with a signed token of its own, because some have age rules of their own (REGION-1).
- `components/AgeRefusal.tsx` also refuses someone under their country's minimum age (16 in Australia, Q19); `src/lib/age-rules.ts` has `ageRuleOutcome()`, which takes the exact age.
- `components/SignUpCardFlow.tsx`: the changing part of the sign-up card (invite gate or form).

Google, Apple, Microsoft and passkeys (S1-E2-09), behind the `social_login` and `passkey_login` flags:

- `components/SocialSignUp.tsx`: "or join with" (board H01d) under the sign-up form, with `SocialButtons` in its `row` look (one centred row of the providers' own logos, `src/assets/brands/`, boards H01 and H05, NEWLOOK-11) and the age line (the date of birth is still asked); `useSignUpForm.continueWith()` checks everything but the email and password first.
- `components/OtherWaysToLogIn.tsx`: after the log-in form, `OrDivider` ("or log in with"), then the providers' tiles with "Use a passkey" at the end of the same row (board H05, NEWLOOK-11). `SignInPage` sits in `JoinBand` like the sign-up page.
- `components/SocialReturnPage.tsx`: `/auth/social-return`, where the providers send the person back, on the lilac joining band (board H04, NEWLOOK-11); `api/socialReturn.ts` decides what happens.
- `api/socialSignIn.ts`: leaving for a provider, the answers kept in sessionStorage, `finish_social_sign_up()`, `cancel_social_sign_up()` and the passkey log-in.
- `api/staffSignIn.ts` (S1-E2-07c): `finish_staff_sign_in()`, which makes or recognises a staff account after a Google sign-in on the staff domain (the return page then goes to `/staff`), and `is_staff_email()`, which lets the sign-up form refuse a staff address in words.
- Settings › Ways to log in lives in `src/features/account/` (`LoginMethodsSection`).

The country and its age rules (MARKETS-1):
- `api/ageRules.ts` and `hooks/useAgeRules.ts`: the age rules by country (`country_age_rules`, public read); the rules themselves are mirrored in `src/lib/age-rules.ts`.

Texts (NEWLOOK-5b):
- `registerAuthTranslations.ts`: the "auth" namespace (`src/locales/ro/auth.json`, `en/auth.json`) loads with the auth screens, not with every page. Every component that shows auth text calls `useAuthTranslation()` instead of `useTranslation('auth')`, so the text is registered on its first render, wherever the component is borrowed (Settings, the staff sign-in, the account deletion check).
