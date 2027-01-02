/*
 * Migration: a short site notice to members that a report keeps a copy of the text (S1-E10-40).
 *
 * Why: Terms 1.3 and Privacy notice 1.5 say it since 31 Dec 2026, and GDPR art. 13(3) asks that members
 * hear about it before the site does it. So this notice comes first, on 4 January 2027, and the switch
 * keep_reported_text goes on in a later release, two weeks after it (Vera, PRIVACY, 1 Jan 2027).
 * What it does: publishes one notice in ten languages, on every page, for signed-in members only
 * (NOTICE-1), for 30 days like the notice about Privacy notice 1.6. It links to the Privacy notice,
 * which gives the times. The words: Laura (LEGAL) and Robin (LANGUAGES). Staff can edit it or end it
 * earlier in Staff > Website.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * website_content('notice'), shown by NoticeStrip at the top of every page.
 * Running it twice adds nothing: a notice with this key is published only once.
 * Tested in: supabase/tests/database/750-notice-reports-keep-the-text.test.sql.
 */
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, show_until, published_at)
select 'notice', 'reports-keep-the-text', null, null,
  jsonb_build_object(
    'texts', jsonb_build_object(
      'en', $t$New Terms and Privacy notice: we keep a copy of a text that someone reports.$t$,
      'ro', $t$Termeni noi și Notă de confidențialitate nouă: păstrăm o copie a textelor raportate.$t$,
      'sv', $t$Nya villkor och ny integritetspolicy: vi sparar en kopia av texter som någon anmäler.$t$,
      'nb', $t$Nye vilkår og ny personvernerklæring: Vi beholder en kopi av tekster som noen rapporterer.$t$,
      'da', $t$Nye vilkår og ny privatlivspolitik: Vi beholder en kopi af tekster, som nogen rapporterer.$t$,
      'de', $t$Neue Nutzungsbedingungen und neue Datenschutzerklärung: Wir behalten eine Kopie von gemeldeten Texten.$t$,
      'fr', $t$Nouvelles conditions et nouvelle politique de confidentialité : nous gardons une copie des textes signalés.$t$,
      'es', $t$Nuevas condiciones y nueva política de privacidad: conservamos una copia de los textos denunciados.$t$,
      'it', $t$Nuove condizioni e nuova informativa sulla privacy: conserviamo una copia dei testi segnalati.$t$,
      'pt', $t$Novos termos e novo aviso de privacidade: guardamos uma cópia dos textos denunciados.$t$),
    'link', '/legal/privacy',
    'noticeType', 'important',
    'showOn', 'all',
    'audience', 'members'),
  'published', first_days.first_day, first_days.first_day + 30, clock_timestamp()
-- From 4 January, or from the day of the release when that is later.
from (select greatest(public.romania_today(), date '2027-01-04') as first_day) as first_days
where not exists (
  select 1 from public.cms_versions as versions
  where versions.content_kind = 'notice' and versions.entry_key = 'reports-keep-the-text');
