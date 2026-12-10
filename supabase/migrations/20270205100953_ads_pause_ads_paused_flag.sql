-- ads_pause: switch every advert off with one flag until the platform is big enough for ads.
--
-- Decision: ADS-PAUSE (Robert, 9 Dec 2026, project chat): Google AdSense did not approve the site,
--   so no ads for now, until at least 1,000 members post regularly; the ad placeholders come off
--   the website. Nothing about how ads work is removed: the slots, house ads, sponsors and the ad
--   network stay built, so ads come back by switching this one flag off (Staff > Settings).
-- What it changes:
--   1. a new public flag, `ads_paused`, ON from this migration (staging and the live site);
--   2. ads_are_barred() also answers true while the flag is on. Every advert asks it first:
--      page_ads() (every page slot: our own "From us" ads, sponsors and the network) and
--      reader_rail_ad() (the wide reader's two rails), so nothing is drawn anywhere.
-- What stays: the "Sponsored by" line on a list or contest page is a credit, not an ad slot, and
--   is untouched (there are no live sponsor campaigns today). Local development and CI keep ads on
--   (supabase/seed.sql switches the flag off), so the ad tests keep proving how ads behave.
-- Who calls it: page_ads(), reader_rail_ad(); the front end reads the flag through
--   src/features/ads/hooks/useAdsPaused.ts so a page doesn't even hold space for a slot.
-- Personal data: none.

/* ---------- 1. The switch ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('ads_paused', true, true,
   'While on, no advert of any kind shows anywhere: page slots, our own ads, sponsors and the ad network (ADS-PAUSE; Robert, 9 Dec 2026: no ads until about 1,000 members post regularly). Switch off to bring ads back.')
on conflict (key) do nothing;

/* ---------- 2. Every advert asks the same question first ---------- */

/**
 * ads_are_barred: whether no advert of any kind may show on this page for this reader.
 *
 * Inputs: the page's context (space_slug, story_slug among others). Returns: true while ads are
 *   paused (ADS-PAUSE, Robert, 9 Dec 2026), for a reader who pays to read without ads (WIDE-3),
 *   in a class space or on a class-only story (S1-E12-01, Q70); false otherwise. Errors: none.
 * Where it fits: page_ads() and reader_rail_ad() ask it before choosing any ad.
 */
create or replace function public.ads_are_barred(context jsonb)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- The pause comes first: while it is on, nothing else matters (ADS-PAUSE).
  select public.is_feature_enabled('ads_paused')
      -- A reader who pays to read without ads (WIDE-3).
      or public.is_premium_reader()
      -- A class space shows no ads (Q70).
      or exists (select 1 from public.spaces
                 where spaces.slug = context ->> 'space_slug' and spaces.kind = 'class')
      -- Nor does a story shared only with a class (Q70).
      or exists (select 1 from public.stories
                 where stories.slug = context ->> 'story_slug' and stories.class_only);
$$;
comment on function public.ads_are_barred(jsonb) is
  'Internal: no ads while ads_paused is on (ADS-PAUSE), for a premium reader (WIDE-3), in a class space or on a class-only story (S1-E12-01, Q70).';
revoke execute on function public.ads_are_barred(jsonb) from public, anon, authenticated;
