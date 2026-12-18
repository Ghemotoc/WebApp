-- COUNTRY-4: a story may be hidden in up to 250 countries, not 60, so a classic that is public
-- domain in only one or two countries can still be loaded and shown only there (the classics
-- loader, 18 Dec 2026, via the coordinator: 2,193 December classics, most of them science fiction
-- free only in the US, are hidden in up to 243 countries and were refused by the old cap).
--
-- What it changes: the stories_hidden_in_countries_are_codes check and clean_country_codes() both
--   allow 250 codes (ISO 3166-1 has 249, so every country but one fits). Nothing else changes:
--   the codes still have to be two capital letters, and a writer still picks from the same list.
-- Who calls it: set_my_story_hidden_countries(), admin_set_classic_hidden_countries() and the
--   classics loader (load-classic.sql), through clean_country_codes() and the check.
-- What it calls next: nothing new. No table, policy, grant or personal data is added.
-- Tests: supabase/tests/database/552-country4-hide-in-more-countries.test.sql.

-- Step 1: the check on the column. Re-adding it checks every story again; the old cap was lower,
-- so every row already passes.
alter table public.stories
  drop constraint stories_hidden_in_countries_are_codes,
  add constraint stories_hidden_in_countries_are_codes check (
    cardinality(hidden_in_countries) <= 250
    and array_to_string(hidden_in_countries, ',') ~ '^([A-Z]{2}(,[A-Z]{2})*)?$');

/**
 * clean_country_codes: a list of country codes in one form: capitals, no repeats, in order.
 *
 * Inputs: the codes as sent. Returns: the cleaned list (empty for null).
 * Raises check_violation (hint 'invalid_country') for anything that isn't two letters, and
 *   (hint 'too_many_countries') for more than 250 (COUNTRY-4; 60 before).
 * Where it fits: set_my_story_hidden_countries() and admin_set_classic_hidden_countries().
 */
create or replace function public.clean_country_codes(codes text[])
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  cleaned text[];
begin
  -- Step 1: capitals, trimmed, each once, in alphabetical order.
  cleaned := coalesce(array(
    select distinct upper(btrim(code)) from unnest(coalesce(codes, '{}'::text[])) as code
    order by 1), '{}'::text[]);
  -- Step 2: every one a two-letter code, and not too many.
  if exists (select 1 from unnest(cleaned) as code where code !~ '^[A-Z]{2}$') then
    raise exception 'That isn''t a country code.' using errcode = 'check_violation', hint = 'invalid_country';
  end if;
  if cardinality(cleaned) > 250 then
    raise exception 'Choose at most 250 countries.' using errcode = 'check_violation', hint = 'too_many_countries';
  end if;
  return cleaned;
end;
$$;
