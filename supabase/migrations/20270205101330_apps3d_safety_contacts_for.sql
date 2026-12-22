-- APPS-3d: the safety contacts a reader sees above the reasons of a report, in one call.
--
-- The website reads the safety_contacts table and works out the country itself (S1-E10-13a). The
-- apps call functions only, so this one function gives them the same answer: the country's
-- emergency number, children's helpline, child abuse reporting line and youth crisis line, or the
-- two international directories when the country has none.
-- Who calls it: apps/kotlin/shared/data (SafetyContactRepository), for the Report sheet.
-- What it calls: safety_contacts (readable by everyone) and note_safety_contact_gap().
-- Tests: supabase/tests/database/586-apps3d-safety-contacts-for.test.sql.

/**
 * safety_contacts_for: the contacts to show, in the order the website shows them.
 *
 * Inputs: wanted_country, two letters: the country the reader picked, or the connection's for a
 *   signed-out reader; null means "the country of my account".
 * Returns: one row per contact. country_code is the country the contacts are for, or null when the
 *   rows are the international directories. A column with nothing in it is null.
 * Raises: check_violation when wanted_country isn't two letters.
 * Where it fits: Report sheet in an app -> this -> the contacts above the reasons.
 * It runs with the caller's own rights: the contacts are public and an account reads its own row.
 */
create or replace function public.safety_contacts_for(wanted_country text default null)
returns table (
  country_code text,
  kind public.safety_contact_kind,
  label text,
  phone_number text,
  link text,
  opening_hours text,
  opening_hours_ro text
)
language plpgsql
set search_path = ''
as $$
declare
  shown_country text := upper(btrim(wanted_country));
  -- The kinds a reader sees, in order (decided 23 Oct 2026, Q9a); the others are for staff.
  shown_kinds public.safety_contact_kind[] :=
    array['emergency', 'child_helpline', 'csam_hotline', 'crisis_youth']::public.safety_contact_kind[];
  is_covered boolean;
begin
  -- Step 1: the country asked for, else the account's own.
  if shown_country is null and (select auth.uid()) is not null then
    select upper(profiles.country_code) into shown_country
    from public.profiles where profiles.id = (select auth.uid());
  end if;
  if shown_country !~ '^[A-Z]{2}$' then
    raise exception 'A country code has two letters.' using errcode = 'check_violation';
  end if;
  -- Step 2: a country without contacts is counted for staff, never who asked. ZZ holds the
  -- international directories and is never a country.
  is_covered := shown_country is not null and shown_country <> 'ZZ' and exists (
    select 1 from public.safety_contacts
    where safety_contacts.country_code = shown_country and safety_contacts.kind = any (shown_kinds));
  if shown_country is not null and shown_country <> 'ZZ' and not is_covered then
    perform public.note_safety_contact_gap(shown_country);
  end if;
  -- Step 3: the country's contacts, or the directories (Q9c).
  return query
    select case when is_covered then shown_country end,
      contacts.kind, contacts.label, contacts.phone_number, contacts.link,
      contacts.opening_hours, contacts.opening_hours_ro
    from public.safety_contacts as contacts
    where contacts.country_code = case when is_covered then shown_country else 'ZZ' end
      and contacts.kind = any (shown_kinds)
    order by array_position(shown_kinds, contacts.kind), contacts.position;
end;
$$;

comment on function public.safety_contacts_for(text) is
  'The safety contacts of a country (or of the caller''s account), or the international directories (APPS-3d; S1-E10-13a).';
revoke all on function public.safety_contacts_for(text) from public;
-- Signed-out readers too: someone in danger never has to sign in to see a number.
grant execute on function public.safety_contacts_for(text) to anon, authenticated;
