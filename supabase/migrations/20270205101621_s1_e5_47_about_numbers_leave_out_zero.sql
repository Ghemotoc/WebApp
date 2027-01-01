-- S1-E5-47: the About us page leaves out only the card whose number is 0, not the whole section.
--
-- What it is for: with a single number at 0 the page showed none of its totals. A visitor should
-- see how big the platform is as soon as there are numbers to show.
--
-- How it works: about_page_numbers() now passes a 0 on, and the page draws no card for it
-- (src/features/landing-pages/lib/aboutNumberCards.ts). The page also needs three cards or it leaves
-- the section out. A count older than a day still gives nothing.
--
-- What stays the same: the counting, the stored line, who may call the function and the lower limit
-- of 5 members for a country. A page that is still open from before refuses a 0 and shows no section.
-- Test: 719-about-page-numbers.test.sql.

/**
 * about_page_numbers: the numbers of the About us page.
 * Returns: {"members", "countries", "member_works", "languages", "classic_authors",
 * "classic_works"}, or null when there is no count yet or the count is older than a day. A number
 * can be 0: the page leaves its card out.
 * Who may call it: everyone, signed in or not, because it is a public page and these are totals.
 */
create or replace function public.about_page_numbers()
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'members', kept.members,
    'countries', kept.countries,
    'member_works', kept.member_works,
    'languages', kept.languages,
    'classic_authors', kept.classic_authors,
    'classic_works', kept.classic_works)
  from public.about_page_numbers_kept as kept
  where kept.counted_at > now() - interval '1 day';
$$;

comment on function public.about_page_numbers() is
  'The totals at the end of the About us page, for everyone: stored numbers only, countries from 5 members up; a 0 is passed on and the page leaves its card out; null when the count is missing or older than a day (S1-E5-15, S1-E5-47).';
