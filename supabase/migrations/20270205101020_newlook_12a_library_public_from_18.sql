/**
 * NEWLOOK-12a: shelves are public only from 18 (board J03, "Shelves and reading lists: Public is
 * possible from 18"; Robert, 4 Dec 2026, 11:17 UTC: bookshelves are private by default, from 18 the
 * member makes them public, and nothing turns public on its own at 18).
 *
 * What it changes:
 * - set_library_audience() refuses `everyone` for a member under 18 (message_age_group() is not
 *   `adult`: 16 and 17, younger, or an age not known yet). `only_me` and `people_i_follow` stay
 *   open to everyone, as S1-E13-01 built them.
 * - Any member under 18 whose library already shows to everyone goes back to `only_me`, the most
 *   private choice, so the rule holds for rows saved before it.
 * No new table, column or policy: the function keeps its grants (create or replace).
 * Who calls it: PrivacySettingsSection (Settings › Privacy and safety) through
 * useSavePrivacySettings. Tests: supabase/tests/database/489-newlook-12a-library-public-from-18.test.sql.
 */

/**
 * set_library_audience: saves who sees the caller's library shelves.
 * Input: audience (only_me, people_i_follow or everyone). Returns: nothing.
 * Errors: insufficient_privilege (hint signed_out) when signed out; check_violation for an empty
 * choice, and for `everyone` under 18 (hint library_public_from_18).
 * Where it fits: Settings › Privacy and safety → useSavePrivacySettings → this function.
 */
create or replace function public.set_library_audience(audience public.library_audience)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := public.require_live_profile();
  caller public.profiles;
begin
  -- Step 1: a choice is needed.
  if audience is null then
    raise exception 'Choose who can see your library.' using errcode = 'check_violation';
  end if;
  -- Step 2: under 18 the shelves never show to everyone (board J03; Robert, 4 Dec 2026).
  select * into caller from public.profiles where profiles.id = caller_id;
  if audience = 'everyone' and public.message_age_group(caller) <> 'adult' then
    raise exception 'Shelves can be public from 18.'
      using errcode = 'check_violation', hint = 'library_public_from_18';
  end if;
  -- Step 3: save it.
  update public.profiles set library_visible_to = audience where profiles.id = caller_id;
end;
$$;

comment on function public.set_library_audience(public.library_audience) is
  'Saves who sees the caller''s library shelves; everyone only from 18 (S1-E13-01, NEWLOOK-12a).';

-- Rows saved before the rule: a member under 18 whose library shows to everyone goes back to
-- only_me, the most private choice.
update public.profiles
set library_visible_to = 'only_me'
where library_visible_to = 'everyone'
  and public.message_age_group(profiles) <> 'adult';
