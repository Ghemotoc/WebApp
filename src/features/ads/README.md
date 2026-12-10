# Ads

The ad slots on the app's pages (story S1-E12-01). Every reader sees non-personalised ads,
visitors included (ADS; Robert, 2 Dec 2026, replacing bundle G7e's "no ads for visitors"), but
not in class spaces, on class-only stories, for ad-free readers or on Erotica; there are none on
the home page (Robert's design rules, 7 Nov 2026). Built in bundle SPONSORS-a1 (the slots, house
ads and "Why this ad?"); part a2 placed them on every remaining public page, part b3 draws sponsors' ads and the
"Sponsored by" line (the staff screens are in `src/features/sponsors/`), and part d adds the
non-personalised ad network.

**Paused (ADS-PAUSE; Robert, 9 Dec 2026).** Google AdSense did not approve the site, so no ads show
until about 1,000 members post regularly. The `ads_paused` flag (on, Staff › Settings) makes
`ads_are_barred()` answer true for everyone, so `page_ads()` returns no slots and `reader_rail_ad()`
null, and `hooks/useAdsPaused.ts` lets `PageAdSlot` and `LazyRailAd` draw and ask for nothing, with
no reserved space. Nothing else is removed: switching the flag off brings every ad back.
`supabase/seed.sql` keeps the flag off locally and in CI, so the ad tests keep proving how ads behave.

- `api/ads.ts`: `fetchPageAds()` reads `page_ads(page_key, context)`; `adContextFor()` turns the
  page's context into what the server accepts. Only the page's context is sent, never anything
  about the reader.
- `hooks/usePageAds.ts`: one page's slots, kept for five minutes per page, context and account,
  for visitors and members alike (ADS).
- `components/PageAdSlot.tsx`: what a page places, one per slot (at most two per page); a long
  story grid places its slot again as a banner across a row after every two rows, never closer than 10 stories (`StoryGrid`, G7e; user stories 1.5 and 1.9).
  `AdBox.tsx` draws the slot with its label and "Why this ad?"; `HouseAdCreative.tsx` draws our
  own ads (a landing page, Start writing, the classics, the forums); `SponsorAdCreative.tsx` draws
  a sponsor's ad (the checked picture, its line, the link marked `rel="sponsored"` and an optional
  `DiscountCode.tsx` with a Copy button), reading the picture's address with
  `hooks/useSponsorPicture.ts`.
- `components/NetworkAdCreative.tsx` and `lib/adNetwork.ts`: the ad network's ad (part d, ADR
  0014). The AdSense script loads only when the slot comes into view, once per page, and every
  request is non-personalised; if it can't load, our own "Start writing" ad shows instead.
- `components/SponsoredByLine.tsx` and `hooks/useSponsorCredit.ts`: "Sponsored by <sponsor>" on a
  category's list (`StoryListHeader`) and a contest's page (`LandingPageScreen`), read with
  `fetchSponsorCredit()` from `sponsor_credit()`. It never changes what a list holds or its order.
- `hooks/useSponsorCounting.ts`: one impression each time a sponsor's ad or line appears and one
  click each time its link is followed, through `recordSponsorEvent()` (part c, S1-E12-03). Only
  the campaign's key is sent.
- `lib/whyThisAd.ts`: the "Why this ad?" sentence from the page's category, tag and language.
- `registerAdsTranslations.ts`: the `ads` locale namespace (`src/locales/*/ads.json`).
- `components/RailAd.tsx` (fetched through `LazyRailAd.tsx`), `hooks/useRailAd.ts` and `api/railAds.ts`: the wide reader's two thin
  160 × 600 advert rails (WIDE-2, board B18-ReaderWide). `reader_rail_ad()` answers the ad
  network's ad only once AdSense is switched on and set up, and null in a class space, on a
  story labelled Erotica or for an ad-free reader; visitors and readers under 16 get them too (ADS). The
  rails are not rows of `ad_slots`, so staff can't book them and the page keeps its two slots.
