-- LEGAL-COUNTRY-1: the site notice that tells members about Privacy notice 1.6 (Robert, 22 Dec
-- 2026, 21:09 UTC, decision card "Publish Privacy notice 1.6": "Version 1.6 and the site notice
-- go live, then the card turns on the same day").
--
-- Why: Privacy notice 1.6 (migration 20270205101305) adds a new purpose for data already held:
-- how many members each country has may be shown as a total. GDPR art. 13(3) says people are told
-- before their data is used for a new purpose, so this strip goes live in the same release,
-- before the countries card on the About us page, which this release does not switch on.
--
-- What it does: publishes one notice for every country (market_code null), on every page, in
-- English and Romanian, from today for 30 days (Claude's choice of length). It links to the
-- Privacy notice. Staff can edit it or end it earlier in Staff > Website. The text is at most 120
-- characters in each language, the limit of a notice (S1-E11-10).
-- Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
-- website_content('notice'), shown by NoticeStrip at the top of every page.
-- Running it twice adds nothing: a notice with this key is published only once.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, show_until, published_at)
select 'notice', 'privacy-notice-1-6', null, null,
  jsonb_build_object(
    'texts', jsonb_build_object(
      'en', $t$We updated the Privacy notice. We may now show how many members a country has, only for countries with five or more.$t$,
      'ro', $t$Am actualizat Nota de confidențialitate. Putem arăta acum câți membri are o țară, doar pentru țările cu minimum cinci.$t$),
    'link', '/legal/privacy',
    'noticeType', 'important',
    'showOn', 'all'),
  'published', public.romania_today(), public.romania_today() + 30, clock_timestamp()
where not exists (
  select 1 from public.cms_versions as versions
  where versions.content_kind = 'notice' and versions.entry_key = 'privacy-notice-1-6');
