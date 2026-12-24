-- Database tests for the lines on public pages that were no longer true (stories S1-E11-87 and
-- S1-E14-18; migration s1_e11_60_guides_and_teachers_data).
-- What it proves: on /c/apps, /c/read, /c/about, /c/together, /c/teachers and /c/plans each old
-- line is gone and the new one is there, in English and Romanian, the search description of
-- /c/read included; every one of these pages still passes the checks Publish runs; and the Help
-- page about warnings says how long nobody may open another account.
-- The page's questions for search engines come from the same text, so they need no check of their own.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

create temporary table changed_lines (
  page_slug text, language_code text, old_words text, new_words text
);
insert into changed_lines values
  ('apps', 'en',
    'For now we’re a website. Apps for phones, tablets and computers come after the web launch.',
    '{{productName}} is a website today. Apps for phones, tablets and computers come next.'),
  ('apps', 'ro',
    'Deocamdată suntem un site. Aplicațiile pentru telefon, tabletă și calculator vin după lansarea site-ului.',
    'Astăzi, {{productName}} e un site. Urmează aplicațiile pentru telefon, tabletă și calculator.'),
  ('read', 'en',
    'First chapters need no account.',
    'Classics need no account.'),
  ('read', 'ro',
    'Primele capitole nu cer cont.',
    'Clasicii nu cer cont.'),
  ('read', 'en',
    '"Is it safe for younger readers?"',
    '"How does {{productName}} protect younger readers?"'),
  ('read', 'ro',
    '"E sigur pentru cititorii mai tineri?"',
    '"Cum îi protejează {{productName}} pe cititorii mai tineri?"'),
  ('read', 'en',
    'Yes. A story rated above a reader’s age never shows to that reader.',
    'A story rated above a member’s age stays hidden from that account.'),
  ('read', 'ro',
    'Da. O poveste clasificată peste vârsta cititorului nu i se arată niciodată.',
    'Dacă o poveste are o clasificare peste vârsta unui membru, rămâne ascunsă pentru contul lui.'),
  ('about', 'en',
    'A free, safe place to read and write,',
    'A free place to read and write,'),
  ('about', 'ro',
    'Un loc gratuit și sigur pentru citit și scris,',
    'Un loc gratuit pentru citit și scris,'),
  ('read', 'en',
    '{{classicsCount}} classics, each checked word for word against its source.',
    '{{classicsCount}} classics, with the source named on every one.'),
  ('read', 'ro',
    '{{classicsCount}} clasici, fiecare verificat cuvânt cu cuvânt cu sursa.',
    '{{classicsCount}} clasici, fiecare cu sursa indicată.'),
  ('together', 'en',
    'Adults can never message under-16s."',
    'Adults can never message under-16s. At 16 and 17, messages from adults stay off until you turn them on."'),
  ('together', 'ro',
    'Adulții nu le pot scrie niciodată celor sub 16 ani."',
    'Adulții nu le pot scrie niciodată celor sub 16 ani. La 16 și 17 ani, mesajele de la adulți sunt oprite până le pornești tu."'),
  ('teachers', 'en',
    'pays for a class space licence. The licence keeps ads out of class and pupils’ data unsold.',
    'pays for a class space license. The license keeps ads out of class. Students’ data is never sold.'),
  ('teachers', 'ro',
    'Licența ține reclamele departe de clasă, iar datele elevilor nu se vând.',
    'Datorită licenței, în clasă nu apar reclame. Datele elevilor nu se vând niciodată.'),
  ('teachers', 'en',
    '"A term with {{productName}}"',
    'for the first four weeks"'),
  ('teachers', 'ro',
    '"Un semestru cu {{productName}}"',
    'pentru primele patru săptămâni"'),
  ('plans', 'en',
    'Join by 31 January: Pro',
    'Join by 31 January 2027: Pro'),
  ('plans', 'ro',
    'până pe 31 ianuarie: Pro',
    'până pe 31 ianuarie 2027: Pro');

-- One page's live text in one language: its blocks and its words for search engines.
create function pg_temp.page_words(wanted_slug text, wanted_language text) returns text
language sql as $$
  select concat(string_agg((blocks.block -> wanted_language)::text, ' '),
                max((live.content #> array['search', wanted_language])::text))
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') as blocks (block)
  where pages.slug = wanted_slug;
$$;

select is_empty(
  $$ select page_slug, language_code, old_words from changed_lines
     where strpos(pg_temp.page_words(page_slug, language_code), old_words) > 0
       -- The end of an answer that got one more sentence is not an old line.
       and strpos(new_words, rtrim(old_words, '"')) = 0 $$,
  'no page still shows an old line');

select is_empty(
  $$ select page_slug, language_code, new_words from changed_lines
     where strpos(pg_temp.page_words(page_slug, language_code), new_words) = 0 $$,
  'every page shows its new line in both languages');

select is_empty(
  $$ select pages.slug, public.landing_page_problems(pages.page_type, live.content)
     from public.landing_pages as pages
     cross join lateral public.landing_page_live_version(pages.id) as live
     where pages.slug in (select page_slug from changed_lines)
       and cardinality(public.landing_page_problems(pages.page_type, live.content)) > 0 $$,
  'every changed page passes the checks Publish runs');

select ok(
  (select live.content ->> 'body' like '%You may not open another one while the ban lasts.%'
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'warnings-limits-and-appeals' and live.language_code = 'en'),
  'the English Help page says how long nobody may open another account');

select ok(
  (select live.content ->> 'body' like '%Nu ai voie să deschizi alt cont cât timp durează interdicția.%'
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'warnings-limits-and-appeals' and live.language_code = 'ro'),
  'the Romanian Help page says the same');

select * from finish();
rollback;
