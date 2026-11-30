-- Migration: "Popular in" lists only the countries we have members in (Robert, 30 Nov 2026,
-- 11:17 UTC: "Popular in should show only in the countries we have users").
--
-- What it does:
-- 1. popular_in_countries_with_members(): the countries on the popular_in_countries setting where
--    at least one member lives, by the country on their profile. A member counts once their email
--    is confirmed and their account isn't deleted; the classics account never counts, because it
--    isn't a person. The answer is only the country codes, never how many members, so nobody can
--    learn more than "someone here uses the site".
-- Who calls it: the "Popular in" drop-down (src/features/discovery/api/popularInCountries.ts),
-- signed in or not. What it calls next: nothing; browse_stories() still checks the setting list,
-- so an old link to a country without members simply shows that country's ranking or the overall one.

/**
 * popular_in_countries_with_members: the "Popular in" countries that have at least one member.
 * Inputs: none. Returns: the two-letter codes, in the setting's order. Errors: none (an empty or
 * broken setting gives no countries, and the drop-down then shows "Everywhere" only).
 * Where it fits: read by the Discover drop-down and the Popular See all page (MARKETS-2d).
 */
create function public.popular_in_countries_with_members() returns setof text
language sql stable security definer set search_path = ''
as $$
  -- Step 1: the countries on the setting, with their place in it so the order is kept.
  with listed as (
    select listed_country.code, listed_country.place
    from public.settings,
         jsonb_array_elements_text(settings.value) with ordinality as listed_country (code, place)
    where settings.key = 'popular_in_countries'
      and jsonb_typeof(settings.value) = 'array'
  )
  -- Step 2: keep a country only when a real, confirmed, not deleted member lives there.
  select listed.code
  from listed
  where listed.code ~ '^[A-Z]{2}$'
    and exists (
      select 1
      from public.profiles
      join auth.users on users.id = profiles.id
      where profiles.country_code = listed.code
        and profiles.deleted_at is null
        and users.email_confirmed_at is not null
        and not public.is_classics_account(profiles.id)
    )
  order by listed.place;
$$;

comment on function public.popular_in_countries_with_members() is
  'The "Popular in" countries where at least one confirmed member lives: codes only, never counts (Robert, 30 Nov 2026; MARKETS-2d).';

-- Who: everyone, signed in or not. Why: the drop-down shows on public Discover pages, and the
-- answer is only a short list of country codes, never a person or a number.
revoke execute on function public.popular_in_countries_with_members() from public;
grant execute on function public.popular_in_countries_with_members() to anon, authenticated;
