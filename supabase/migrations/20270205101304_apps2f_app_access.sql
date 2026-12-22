-- APPS-2f: who may use the apps, and the reading languages a member picked, each in one call.
--
-- Staff never reach an app (Robert, 1 Dec 2026; ADR 0017): an account on the staff domain signs in
-- on the website only. The apps ask my_app_access() right after signing in and again at launch, and
-- sign a website-only account out. This is a courtesy on top of the real protection: every admin_*
-- function already refuses a caller without a staff session, whatever the client.
--
-- What it adds:
-- 1. my_app_access(), which also says when a Google or Apple account hasn't joined yet, so an app
--    shows the join step instead of an empty Home.
-- 2. my_reading_languages(), the read half of set_my_reading_languages() (MARKETS-2c). The website
--    reads the profiles column itself; the apps call functions only.
-- Who calls them: apps/kotlin/shared/data (SessionRepository, ReadingLanguagesRepository).
-- Tests: supabase/tests/database/574-apps2f-app-access.test.sql.

/**
 * my_app_access: whether the caller may use the apps.
 *
 * Returns: 'website_only' for a staff account, 'not_joined' for an account with no profile yet
 *   (Google or Apple before the username and date of birth), else 'member'.
 * Raises: insufficient_privilege when nobody is signed in.
 * Where it fits: sign-in in an app -> this -> Home, the join step or signed out again.
 */
create or replace function public.my_app_access()
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  my_email text;
begin
  -- Step 1: signed in.
  if me is null then
    raise exception 'Sign in first.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: staff, by the account or by the address. The address counts on its own, because a
  -- staff address that has never signed in on the website has no profile to say so.
  select users.email into my_email from auth.users where users.id = me;
  if public.is_staff_domain_account(me) or public.is_staff_email(my_email) then
    return 'website_only';
  end if;
  -- Step 3: a member has a profile; anyone else still has to join.
  if exists (select 1 from public.profiles where profiles.id = me) then
    return 'member';
  end if;
  return 'not_joined';
end;
$$;

comment on function public.my_app_access() is
  'Whether the caller may use the apps: member, not_joined or website_only (staff; APPS-2f).';
revoke all on function public.my_app_access() from public, anon;
grant execute on function public.my_app_access() to authenticated;

/**
 * my_reading_languages: the story languages the caller picked.
 *
 * Returns: the codes in the order ticked, or null when none were picked (the default applies).
 * Raises: insufficient_privilege when nobody is signed in.
 * Where it fits: the apps' Home and lists -> this -> browse_stories(language => ...).
 */
create or replace function public.my_reading_languages()
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
begin
  -- Step 1: signed in.
  if me is null then
    raise exception 'Sign in to read your languages.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the caller's own pick, nobody else's.
  return (select profiles.reading_languages from public.profiles where profiles.id = me);
end;
$$;

comment on function public.my_reading_languages() is
  'The story languages the caller picked, or null for the default (APPS-2f; MARKETS-2c).';
revoke all on function public.my_reading_languages() from public, anon;
grant execute on function public.my_reading_languages() to authenticated;
