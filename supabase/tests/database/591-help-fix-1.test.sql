-- Database tests for the corrected Help pages (HELP-FIX-1; migration helpfix1_help_pages_match_the_site).
-- What it proves: the new words are live in both languages, the promises the site doesn't keep and
-- the button names it no longer has are gone, every help page still passes the checks Publish
-- runs, "Reporting and safety" keeps its legal mark and "Join as a teenager" is live.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(11);

-- 1. Seventeen pages in two languages say the new words. One new phrase stands for each page.
select is(
  (select array_agg(expected.entry_key || ':' || expected.language_code
     order by expected.entry_key, expected.language_code)
   from (values
     ('getting-started', 'en', 'Join with an email address, Google, Microsoft or Discord.'),
     ('getting-started', 'ro', 'Înscrie-te cu o adresă de email, Google, Microsoft sau Discord.'),
     ('how-to-covers-and-pictures', 'en', $w$A picture that breaks the rules is hidden or removed, and the person who uploaded it is told why.$w$),
     ('how-to-covers-and-pictures', 'ro', $w$La **Aspect**, alege **Etichetă**, **Titlu mare**, **Inițială**, **Imagine** sau **Personalizată**.$w$),
     ('how-to-schedule-chapters', 'en', $w$The time is the one on this device, and the chapter goes live within 5 minutes of it.$w$),
     ('how-to-schedule-chapters', 'ro', $w$Mutarea unui capitol publicat cere întâi confirmare, pentru că cititorii văd imediat numerele noi.$w$),
     ('how-to-messages', 'en', $w$**No thanks** sends a short, kind reply, and that person can’t ask again for 30 days.$w$),
     ('how-to-messages', 'ro', $w$**Nu, mulțumesc** trimite un răspuns scurt și amabil, iar persoana nu mai poate întreba 30 de zile.$w$),
     ('how-to-delete-account', 'en', $w$Log in within those 14 days and choose **Keep the account**.$w$),
     ('how-to-delete-account', 'ro', $w$Conectează-te în cele 14 zile și alege **Păstrez contul**.$w$),
     ('how-to-class-space', 'en', $w$or open **Together** in the top bar and choose **Join a class**.$w$),
     ('how-to-class-space', 'ro', $w$sau deschide **Împreună** din bara de sus și alege **Intră într-o clasă**.$w$),
     ('how-to-story-atlas', 'en', $w$- **Relationships**: how characters are related, as a list, a map or a family tree.$w$),
     ('how-to-story-atlas', 'ro', $w$- **Relații**: cum sunt legate personajele, ca listă, hartă sau arbore al familiei.$w$),
     ('how-to-reading-settings', 'en', $w$- **Time left**: show the minutes left in the chapter, in the bar or on the page.$w$),
     ('how-to-reading-settings', 'ro', $w$- **Timp rămas**: arată minutele rămase din capitol, în bară sau pe pagină.$w$),
     ('how-to-start-a-story', 'en', $w$Choose who can read it: **Public**, **Unlisted** (only people with the link) or **Private**.$w$),
     ('how-to-start-a-story', 'ro', $w$Alege cine o poate citi: **Publică**, **Nelistată** (doar cei cu linkul) sau **Privată**.$w$),
     ('how-to-ratings-and-labels', 'en', $w$- **Deals with abuse or coercion**: needs a 16+ or 18+ rating and a content note.$w$),
     ('how-to-ratings-and-labels', 'ro', $w$- **Vorbește despre abuz sau constrângere**: cere clasificarea 16+ sau 18+ și o notă de conținut.$w$),
     ('how-to-comments-and-reactions', 'en', $w$In **Story settings**, **Who can comment** has three choices: **Everyone**, **Followers only** or **Nobody**.$w$),
     ('how-to-comments-and-reactions', 'ro', $w$**Oprește comentariile noi** le oprește pentru o vreme.$w$),
     ('how-to-block-someone', 'en', $w$In **Inbox**, open the chat, open **More** and press **Block**.$w$),
     ('how-to-block-someone', 'ro', $w$În **Inbox**, deschide conversația, deschide **Mai multe** și apasă **Blochează**.$w$),
     ('how-to-forums-and-spaces', 'en', $w$Open **Together** in the top bar, then **Forums**, and choose a forum.$w$),
     ('how-to-forums-and-spaces', 'ro', $w$Deschide **Împreună** din bara de sus, apoi **Forumuri**, și alege un forum.$w$),
     ('how-to-follow-writers', 'en', $w$New chapters show in the **Inbox**.$w$),
     ('how-to-follow-writers', 'ro', $w$Capitolele noi apar în **Inbox**.$w$),
     ('how-to-download-data', 'en', $w$choose a story, then **Word**, **PDF** or **Both**, and press **Get files**.$w$),
     ('how-to-download-data', 'ro', $w$alege povestea, apoi **Word**, **PDF** sau **Amândouă**, și apasă **Primește fișierele**.$w$),
     ('how-to-report-something', 'en', $w$In danger right now? Call the local emergency number.$w$),
     ('how-to-report-something', 'ro', $w$Ești în pericol chiar acum? Sună la numărul local de urgență.$w$),
     ('reporting-and-safety', 'en', $w$If you or someone else is in danger right now, call the local emergency number.$w$),
     ('reporting-and-safety', 'ro', $w$Dacă tu sau altcineva sunteți în pericol chiar acum, sunați la numărul local de urgență.$w$)
   ) as expected (entry_key, language_code, phrase)
   where not exists (
     select 1 from public.cms_live_versions('help_page') as live
     where live.entry_key = expected.entry_key
       and live.language_code = expected.language_code
       and position(expected.phrase in live.content ->> 'body') > 0
   )),
  null, 'each corrected help page shows its new words in English and Romanian');

-- 2. False promises: pictures are not checked first, and times are not Romania time.
select is(
  (select array_agg(live.entry_key || ':' || live.language_code order by live.entry_key, live.language_code)
   from public.cms_live_versions('help_page') as live
   where live.entry_key in ('how-to-covers-and-pictures', 'how-to-schedule-chapters')
     and live.content ->> 'body' ~* '(checked before|verificată înainte|picture being checked|imaginea se verifică|romania time|ora româniei)'),
  null, 'Help no longer promises a picture check or a publishing time in Romania time');

-- 3. Old names: the legal page and the report guide use the name on the screen.
select is(
  (select count(*) from public.cms_live_versions('help_page') as live
   where live.content ->> 'body' ~ '(My reports and decisions|Raportările și deciziile mele|Fir nou)'),
  0::bigint, 'Help uses today''s names for Reports and decisions and for New thread');

-- 4. The emergency line is true in every country, not only in the EU.
select is(
  (select count(*) from public.cms_live_versions('help_page') as live
   where live.entry_key in ('reporting-and-safety', 'how-to-report-something')
     and (live.content ->> 'body' like '%call the local emergency number. In the EU it is 112.%'
          or live.content ->> 'body' like '%Call the local emergency number. In the EU it is 112.%'
          or live.content ->> 'body' like '%la numărul local de urgență. În UE este 112.%')),
  4::bigint, 'both safety pages name the local emergency number first, then 112 for the EU');

select is(
  (select count(*) from public.cms_live_versions('help_page') as live
   where live.entry_key = 'reporting-and-safety' and live.content ->> 'isLegal' = 'true'),
  2::bigint, 'Reporting and safety is still marked as legal text in both languages');

-- 5. The question tells visitors what opens without an account.
select is(
  (select live.content ->> 'answer' from public.cms_live_versions('question') as live
   where live.entry_key = 'read-without-account' and live.language_code = 'en'),
  'Yes, in part. Classics open in full. Other stories show the start of each chapter, and a free account opens the rest. It also adds comments, follows and a library.',
  'the English answer says a visitor reads classics in full and the start of other chapters');

select is(
  (select live.content ->> 'answer' from public.cms_live_versions('question') as live
   where live.entry_key = 'read-without-account' and live.language_code = 'ro'),
  'Da, în parte. Clasicii se deschid integral. Celelalte povești arată începutul fiecărui capitol, iar un cont gratuit deschide restul. Contul adaugă și comentarii, urmăriri și o bibliotecă.',
  'the Romanian answer says the same');

-- 6. "Join as a teenager" is live and marked as legal text, without the sentence that waits for
-- Privacy notice 1.1 (a parent or guardian sending their own ID).
select is(
  (select array_agg(live.language_code || ':' || (live.content ->> 'section') order by live.language_code)
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'join-as-a-teenager' and live.content ->> 'isLegal' = 'true'),
  array['en:Start here', 'ro:Începe de aici'],
  'Join as a teenager is live in both languages, under Start here, marked as legal text');

select is(
  (select count(*) from public.cms_live_versions('help_page') as live
   where live.entry_key = 'join-as-a-teenager'
     and live.content ->> 'body' ~ '(can send theirs|îl poate trimite pe al lui)'),
  0::bigint, 'the page doesn''t mention a parent''s own ID before the Privacy notice does');

-- The age check takes only a selfie (Terms of use 1.0, section 2), so Help never offers an ID check.
select is(
  (select array_agg(live.language_code order by live.language_code)
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'join-as-a-teenager'
     and (live.content ->> 'body' like '%Didit estimates age from a selfie, and we never get the photo.%'
       or live.content ->> 'body' like '%Didit estimează vârsta dintr-un selfie, iar noi nu primim niciodată fotografia.%')),
  array['en', 'ro'],
  'Join as a teenager says the age check is a selfie, in both languages');

-- 7. Every live help page passes the checks Publish runs (links included).
select is(
  (select array_agg(live.entry_key || ':' || live.language_code order by live.entry_key, live.language_code)
   from public.cms_live_versions('help_page') as live
   where cardinality(public.cms_content_problems(live)) > 0),
  null, 'every live help page passes the checks Publish runs');

select * from finish();
rollback;
