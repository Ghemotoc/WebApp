-- ads_for_everyone: non-personalised ads for visitors, free and Pro members and under-16s.
--
-- Decision: ADS (Robert, 2 Dec 2026, logged in the master plan's Decision log on 3 Dec 2026):
--   ads are never personalised, anywhere. Non-personalised ads show to logged-out visitors (the
--   free classics pages included), to free and Pro members and to signed-in under-16s. No ads in
--   class spaces or on class-only stories, for readers who pay to read without ads, or on Erotica.
--   This replaces "no ads for visitors" (G7e, 7 Nov 2026) and "no network ads for readers under
--   16 or of unknown age" (Robert, 27 Nov 2026).
-- What it changes:
--   1. network_ads_barred(): only Erotica (a story with an 18+ genre) bars the network's ads now;
--      a reader's age no longer does;
--   2. reader_rail_ad(): a signed-out visitor gets the wide reader's rails too, so anon may call it.
-- What stays: ads_are_barred() (class spaces, class-only stories, ad-free readers) bars every ad;
--   page_ads() was already open to visitors; every ad request asks the network for
--   non-personalised ads (src/features/ads/lib/adNetwork.ts, S1-E12-04 criterion 1).
-- Who calls it: fill_ad_slot() and reader_rail_ad(); src/features/ads (usePageAds, useRailAd).
-- Personal data: none. The server's answer depends only on the page's own context.

/**
 * network_ads_barred: whether the ad network may not fill an ad on this page.
 *
 * Inputs: the page's context (story_slug among others). Returns: true on a story labelled
 *   Erotica (one of its genres is an 18+ genre); false otherwise, whoever reads (ADS; Robert,
 *   2 Dec 2026: non-personalised ads for under-16s and visitors too). Errors: none.
 * Where it fits: fill_ad_slot() and reader_rail_ad().
 */
create or replace function public.network_ads_barred(context jsonb)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- The one gate: a story labelled Erotica, that is one of its genres is an 18+ genre.
  select exists (
    select 1
    from public.stories
    join public.genres on genres.slug = any(stories.genre_slugs)
    where stories.slug = context ->> 'story_slug'
      and genres.minimum_rating = '18_plus');
$$;
comment on function public.network_ads_barred(jsonb) is
  'Internal: no network ads on a story with an 18+ (erotica) genre; every reader may see non-personalised ads otherwise (Robert, 2 Dec 2026; replaces the under-16 bar of 27 Nov 2026).';

/**
 * reader_rail_ad: the ad network's ad for the wide reader's two 160 x 600 rails, or null.
 *
 * Inputs: the chapter's context (story_slug, language). Returns: the network's account and ad
 *   unit, never anything about the reader; null until AdSense is set up, or where ads are barred.
 * Errors: none. Where it fits: src/features/ads/api/railAds.ts, for visitors and members alike
 *   since ADS (Robert, 2 Dec 2026; replaces G7e's "no ads for visitors").
 */
create or replace function public.reader_rail_ad(context jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  clean_context jsonb := coalesce(context, '{}'::jsonb);
begin
  -- Step 1: the rails are the network's only, so nothing until AdSense is on and set up.
  if not public.ad_network_is_ready() then
    return null;
  end if;
  -- Step 2: the same bars as every other ad: class spaces, class-only stories and ad-free
  -- readers (ads_are_barred()), and Erotica (network_ads_barred()).
  if public.ads_are_barred(clean_context) or public.network_ads_barred(clean_context) then
    return null;
  end if;
  -- Step 3: the account and the ad unit, and nothing about the reader.
  return jsonb_build_object('key', 'network', 'label', 'ad', 'kind', 'network',
    'page_slug', null, 'title_ro', null, 'title_en', null,
    'publisher_id', public.setting_value('ad_network_publisher_id') #>> '{}',
    'slot_id', public.setting_value('ad_network_slot_id') #>> '{}');
end;
$$;
comment on function public.reader_rail_ad(jsonb) is
  'Public: the ad network''s ad for the wide reader''s two 160 x 600 rails, or null; for visitors and members alike (WIDE-2; ADS, Robert, 2 Dec 2026).';

-- Visitors read chapters too (the free classics), so they may ask for the rails.
grant execute on function public.reader_rail_ad(jsonb) to anon;
