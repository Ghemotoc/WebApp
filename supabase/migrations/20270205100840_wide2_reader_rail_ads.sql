-- WIDE-2: the wide reader's two thin advert rails (board B18-ReaderWide, approved by Robert,
-- 27 Nov 2026, 17:47 UTC).
--
-- What it adds: reader_rail_ad(context), the one ad both 160 x 600 rails beside a chapter show.
-- The rails are the ad network's only (Robert: "switched on only once AdSense is live"), so the
-- function answers null until the network is switched on and set up (ad_network_is_ready(),
-- S1-E12-04, ADR 0014), and never fills them with our own or a sponsor's ads.
-- Why not two rows in ad_slots: that table holds at most two slots per page, which staff book
-- for sponsors (S1-E12-05). The rails are neither bookable nor counted among the page's two, so
-- they stay out of the slot catalogue and the staff placement board.
-- Who calls it: src/features/ads/api/railAds.ts (the reader's ReaderRails).

/**
 * reader_rail_ad(context): the ad network's ad for the reader's rails, or null.
 *
 * Inputs: context, the page's own context as page_ads() takes it (story_slug, language); nothing
 * about the reader is sent.
 * Returns: the same network ad object page_ads() returns (key, label 'ad', kind 'network', the
 * publisher ID and the ad unit), or null when no rail may show.
 * Null when: the caller is signed out (only signed-in readers see ads, bundle G7e); the network
 * is off or not set up; the story is class-only or in a class space (Q70, ads_are_barred()); or
 * network ads are barred for this story or reader (an Erotica story, a reader under 16 or of
 * unknown age, network_ads_barred(), Robert, 27 Nov 2026).
 * Raises: nothing.
 */
create function public.reader_rail_ad(context jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  clean_context jsonb := coalesce(context, '{}'::jsonb);
begin
  -- Step 1: a signed-out visitor never sees an ad (G7e), so the rails stay empty for them.
  if auth.uid() is null then
    return null;
  end if;
  -- Step 2: the rails are the network's only, so nothing until AdSense is on and set up.
  if not public.ad_network_is_ready() then
    return null;
  end if;
  -- Step 3: the same bars as every other ad: class spaces and class-only stories (Q70), Erotica
  -- and readers under 16 or of unknown age (network_ads_barred()).
  if public.ads_are_barred(clean_context) or public.network_ads_barred(clean_context) then
    return null;
  end if;
  -- Step 4: the account and the ad unit, and nothing about the reader.
  return jsonb_build_object('key', 'network', 'label', 'ad', 'kind', 'network',
    'page_slug', null, 'title_ro', null, 'title_en', null,
    'publisher_id', public.setting_value('ad_network_publisher_id') #>> '{}',
    'slot_id', public.setting_value('ad_network_slot_id') #>> '{}');
end;
$$;

comment on function public.reader_rail_ad(jsonb) is
  'Public: the ad network''s ad for the wide reader''s two 160 x 600 rails, or null (WIDE-2).';

-- Only a signed-in reader asks; a visitor's browser never does (usePageAds and the rails skip them).
revoke all on function public.reader_rail_ad(jsonb) from public;
grant execute on function public.reader_rail_ad(jsonb) to authenticated;
