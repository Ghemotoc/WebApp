/*
 * Migration: a guide page loads only that guide (S1-E5-42; epic S1-E5).
 *
 * Why: every guide page, the Writers' hub and the empty Write page read every guide in full: 65,000
 * characters in English and 290,000 in German, where a page shows one guide and a few cards.
 * What it adds: two read-only functions, guide_cards() for the lists and guide_by_address() for one
 * guide. Both take their rows from website_content(), so the rules stay in one place: only live guides,
 * the visitor's language or else the whole English guide, and never the staff's review date.
 * What it leaves alone: website_content(), and published_guides(), which the apps use.
 * Who calls them: src/features/guides/api/liveGuides.ts and the page server (server/guide-head.ts and
 * server/link-reads.ts).
 */

/**
 * The live guides as cards: only what a list, a card and the order of the guides need.
 *
 * @param visitor_country - the country from the connection, or null; it picks a country's own wording
 * @param wanted_language - the language of the page
 * @returns one row for each live guide, in the columns of website_content()
 * Runs with the caller's own rights: visitors may call website_content() themselves.
 */
create function public.guide_cards(visitor_country text default null, wanted_language text default null)
returns table (entry_key text, market_code text, language_code text, content jsonb, show_from date, show_until date)
language sql stable
set search_path = ''
as $$
  -- The card's fields are named one by one, so a field added to guides later stays out until it is needed.
  select live.entry_key, live.market_code, live.language_code,
    (select jsonb_object_agg(fields.name, fields.value)
     from jsonb_each(live.content) as fields (name, value)
     where fields.name in ('title', 'summary', 'area', 'level', 'order', 'minutes', 'picks', 'related', 'author')),
    live.show_from, live.show_until
  from public.website_content('guide', visitor_country, wanted_language) as live
  order by live.entry_key;
$$;

comment on function public.guide_cards(text, text) is
  'The live writing guides with only their card fields, English when a translation is missing (S1-E5-42).';

/**
 * One live guide in full.
 *
 * @param guide_address - the guide's address, such as "how-to-start-a-story"
 * @param visitor_country - the country from the connection, or null
 * @param wanted_language - the language of the page
 * @returns one row in the columns of website_content(), or none when no live guide has this address
 * Runs with the caller's own rights: visitors may call website_content() themselves.
 */
create function public.guide_by_address(
  guide_address text, visitor_country text default null, wanted_language text default null)
returns table (entry_key text, market_code text, language_code text, content jsonb, show_from date, show_until date)
language sql stable
set search_path = ''
as $$
  select live.entry_key, live.market_code, live.language_code, live.content, live.show_from, live.show_until
  from public.website_content('guide', visitor_country, wanted_language) as live
  where live.entry_key = guide_address;
$$;

comment on function public.guide_by_address(text, text, text) is
  'One live writing guide by its address, English when its translation is missing (S1-E5-42).';

-- Visitors and members read the guides; nobody else needs these functions.
revoke execute on function public.guide_cards(text, text) from public;
revoke execute on function public.guide_by_address(text, text, text) from public;
grant execute on function public.guide_cards(text, text) to anon, authenticated;
grant execute on function public.guide_by_address(text, text, text) to anon, authenticated;
