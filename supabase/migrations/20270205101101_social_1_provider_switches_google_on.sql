/**
 * SOCIAL-1: one switch per sign-in provider, Google, Microsoft and passkeys switched on (Robert, 12 Dec
 * 2026: "Google done", "Passkeys done" and "Microsoft done" after following the setup guide;
 * Apple waits for the paid Apple developer account).
 *
 * Why a switch per provider: social_login alone showed Google, Apple and Microsoft together, so
 * turning it on for Google would also have shown two buttons that lead nowhere. The screens now
 * show a provider only while social_login AND its own switch are on
 * (src/features/auth/api/socialSignIn.ts, enabledSocialProviders()).
 *
 * What it adds:
 *   flags  social_login_google, social_login_microsoft, social_login_apple: public, so the log-in
 *          and join pages can read them signed out (policy feature_flags_select_public);
 *   turns  social_login, social_login_google, social_login_microsoft and passkey_login on. Apple
 *          stays off.
 * Who reads it: useSocialProviders (SocialButtons, SignUpForm, OtherWaysToLogIn,
 * JoinPromptSocialLinks, Settings › Ways to log in). Staff change the switches on Staff ›
 * Settings like any other flag. Test: supabase/tests/database/514-social-provider-switches.test.sql.
 * Local and CI: supabase/seed.sql turns social_login off again, so the tests start from the March
 * state and switch it on themselves (e2e/ways-to-log-in.spec.ts).
 */

/* ---------- The three switches ---------- */

-- Public, like social_login itself: the screens decide what to show before anyone signs in.
insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('social_login_google', false, true,
   'Show "Continue with Google" while social_login is on (SOCIAL-1).'),
  ('social_login_microsoft', false, true,
   'Show "Continue with Microsoft" while social_login is on (SOCIAL-1).'),
  ('social_login_apple', false, true,
   'Show "Continue with Apple" while social_login is on. Off until the Apple developer account exists (SOCIAL-1).')
on conflict (key) do nothing;

/* ---------- Google, Microsoft and passkeys go live ---------- */

-- Robert set up the Google client and Supabase's Google provider on 12 Dec 2026, 06:58 UTC, and
-- passkeys (relying party: the site's own domain) at 07:08 UTC, and the Microsoft Entra app (personal and
-- work accounts) with Supabase's Azure provider at 07:26 UTC.
update public.feature_flags
set is_enabled = true, updated_at = now()
where key in ('social_login', 'social_login_google', 'social_login_microsoft', 'passkey_login');
