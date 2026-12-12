/**
 * SOCIAL-2: Discord as a sign-in provider, and log-in with a 6-digit email code (Robert, 12 Dec
 * 2026, 07:07 UTC: "Let's add as sign in also: Discord, Facebook, Magic Links, One-Time
 * Passcodes"; 07:09 UTC card: email codes only, no SMS; 07:19 UTC: "Don't do Facebook"). Magic
 * links were already there ("Email me a log-in link", S1-E2-05).
 *
 * LEGAL (12 Dec 2026, 07:10 UTC): Discord stays switched OFF until the Privacy notice 1.2 names
 * it. 1.2 merged first (migration …101100) and already added social_login_discord, switched on,
 * so this file (numbered 101103, above it) leaves that row as it is. It uses Supabase's plain redirect only (no SDK, pixel or script)
 * and the least Discord gives (identify + email). Email codes need no new Privacy line, so they go
 * live now. Robert finished the Discord app and Supabase's Discord provider at 07:17 UTC.
 *
 * What it changes:
 *   function is_social_provider(): Discord joins Google, Apple and Microsoft, so a Discord sign-up
 *            goes through the same sign-up rules (finish_social_sign_up) and shows in Settings ›
 *            Ways to log in;
 *   flags    social_login_discord: public; added here only where …101100 has not (screens read it
 *            signed out, policy feature_flags_select_public);
 *            email_code_login: public, ON. It shows "Email me a code" on Log in (board H05c).
 * Who reads it: src/features/auth/api/socialSignIn.ts (providerFlagOf), SignInForm.
 * Test: supabase/tests/database/515-discord-and-email-codes.test.sql.
 * Local and CI: supabase/seed.sql turns email_code_login off again, so tests switch it on
 * themselves, like the other sign-in switches.
 */

/* ---------- Which providers ---------- */

/**
 * is_social_provider: true for the sign-in providers: Google, Apple, Microsoft ("azure" in
 * Supabase Auth) and Discord (SOCIAL-2).
 * Input: a provider name. Returns: boolean. Internal.
 */
create or replace function public.is_social_provider(provider text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select provider in ('google', 'apple', 'azure', 'discord');
$$;
comment on function public.is_social_provider(text) is
  'Internal: Google, Apple, Microsoft ("azure") or Discord (S1-E2-09, SOCIAL-2).';
revoke execute on function public.is_social_provider(text) from public, anon, authenticated;

/* ---------- The switches ---------- */

-- Discord: …101100 (Privacy 1.2) already added it switched on, so do nothing keeps that.
-- Elsewhere it starts off (LEGAL). Email codes go live at once.
insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('social_login_discord', false, true,
   'Show "Continue with Discord" while social_login is on. Off until Privacy 1.2 names Discord (SOCIAL-2).'),
  ('email_code_login', true, true,
   'Show "Email me a code" on Log in: a 6-digit code from the email logs the person in (SOCIAL-2).')
on conflict (key) do nothing;
