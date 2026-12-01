-- Migration: sign-up is open from any country (Robert, 30 Nov 2026, 15:10 UTC: "Yes" to "Since the
-- site is open worldwide, is sign-up now open from any country?"; 13:08 UTC: "We are launched
-- worldwide already, but those are markets that we focus on").
--
-- What it does:
-- 1. sign_up_market_outcome() no longer answers 'market_closed' for a country whose market isn't
--    open, or for an unknown country: every country may join. The country's own age rule still
--    applies (MARKETS-1, S1-E2-22): a person too young for their country is refused as before.
-- Because the same function decides the rest, this also means:
-- - a sign-up from outside the focus markets no longer waits on the waiting list for its country
--   (MARKETS-2b); it follows the ordinary waiting list (WAITLIST-1) only while that list is on;
-- - staff can let in anyone already waiting for their country (admin_admit_from_waitlist and
--   admin_admit_waitlist_wave read waitlist_market_outcome(), which reads this function);
-- - an invite no longer needs to "open" a closed country (INVITE-MARKET), since none is closed.
-- What stays: the markets table and its status (focus markets, languages, the legal check note),
-- which other screens still read.
-- Who calls it: create_profile_from_sign_up(), waitlist_market_outcome(), the staff waitlist
-- functions and the Staff › Waitlist country list. What it calls next: age_rule_outcome().

/**
 * sign_up_market_outcome: whether someone this old may join from this country.
 * Inputs: the country code (null when unknown), the year and month of birth, the region code.
 * Returns: 'ok' or 'under_market_age'. It never answers 'market_closed' any more (Robert,
 * 30 Nov 2026), but callers may still compare with it, so the word stays known.
 * Errors: none.
 * Where it fits: the country's door in every sign-up, and the check before staff let someone in.
 */
create or replace function public.sign_up_market_outcome(country_code text, birth_year integer,
  birth_month integer default null, region_code text default '')
returns text
language plpgsql stable security definer set search_path = ''
as $$
begin
  -- Step 1: the invited test admits adults from anywhere (Q6b, Q6c), as before.
  if public.is_feature_enabled('invite_only') and public.is_feature_enabled('adults_only') then
    return 'ok';
  end if;
  -- Step 2: every country is open (Robert, 30 Nov 2026); only the country's own ages can refuse
  -- (S1-E2-22, MARKETS-1). An unknown country gets the default rule ('ZZ') through age_rule_for().
  if public.age_rule_outcome(birth_year, birth_month, country_code, coalesce(region_code, ''))
     in ('blocked', 'under_minimum') then
    return 'under_market_age';
  end if;
  return 'ok';
end;
$$;

comment on function public.sign_up_market_outcome(text, integer, integer, text) is
  'Whether someone this old may join from this country: ok or under_market_age, from the country''s age rule; every country is open (S1-E2-10, MARKETS-1; Robert, 30 Nov 2026).';
