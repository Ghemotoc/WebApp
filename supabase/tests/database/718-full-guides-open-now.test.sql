-- Database tests for the full English writing guides that open before their Fridays (story S1-E11-124;
-- migration s1_e11_124_full_guides_open_now).
-- What it proves: a visitor reads the full text of all nineteen, with its search title and
-- description; nothing is left waiting to replace a later text; the older short text of each is still
-- in the history; no translation gives way to English; and "Show, then tell" stays off the lists,
-- because its address forwards to "Show and tell". "Copyright for writers" says in every language that a
-- copy may stay longer in a few cases (Terms 1.3).
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- The nineteen guides, the Friday each one waited for and the first heading of its full text.
create temporary table opened_guides (entry_key text, first_day date, first_heading text) on commit drop;
insert into opened_guides values
  ('writing-dialogue', date '2027-01-01',
   'Watch it work: a wife, a husband and a rich neighbor'),
  ('how-to-start-a-story', date '2027-01-08',
   'Take a famous opening apart: Jane Eyre'),
  ('writing-your-first-poem', date '2027-01-15',
   'Watch a poem work: a spider and a big question'),
  ('making-characters-people-care-about', date '2027-01-22',
   'Take a famous character apart: Anne Shirley'),
  ('your-first-chapter', date '2027-02-05',
   'Take a first chapter apart: Treasure Island'),
  ('story-structure-in-three-parts', date '2027-02-12',
   'See the three acts in The Wonderful Wizard of Oz'),
  ('beating-writers-block', date '2027-02-19',
   'What causes writer''s block? Find your kind of stuck'),
  ('finding-a-story-idea', date '2027-02-26',
   'Where one famous idea came from: a painted map'),
  ('endings-that-land', date '2027-03-05',
   'Five kinds of story endings, with a classic for each'),
  ('writing-in-chapters', date '2027-03-12',
   'How long should a chapter be?'),
  ('hooks-at-the-end-of-a-chapter', date '2027-03-19',
   'Seven chapter endings from famous books'),
  ('point-of-view', date '2027-03-26',
   'First person point of view: "I"'),
  ('writing-villains', date '2027-04-02',
   'What makes a good villain? Long John Silver'),
  ('goals-conflict-and-stakes', date '2027-04-09',
   'Goal, conflict and stakes in one famous story'),
  ('planning-without-a-plan', date '2027-04-16',
   'Treasure Island began with a map'),
  ('editing-your-own-draft', date '2027-04-23',
   'Jane Austen threw away an ending'),
  ('giving-and-getting-feedback', date '2027-04-30',
   'What Chekhov wrote to a younger writer'),
  ('keeping-a-writing-habit', date '2027-05-07',
   'Anthony Trollope''s writing routine: a watch and a cup of coffee'),
  ('keeping-the-work-yours', date '2027-05-14',
   'Copyright and A Christmas Carol: what happened to Dickens');
grant select on opened_guides to anon;

/* ---------- 1. What a visitor reads ---------- */

set local role anon;

select is(
  (select array_agg(opened.entry_key) from opened_guides as opened
   where not exists (
     select 1 from public.published_guides(null, 'en') as guides
     where guides.entry_key = opened.entry_key and guides.language_code = 'en'
       and guides.content -> 'steps' -> 0 ->> 'heading' = opened.first_heading)),
  null, 'a visitor reads the full text of each of the nineteen guides');

select is(
  (select array_agg(guides.entry_key) from public.published_guides(null, 'en') as guides
   join opened_guides using (entry_key)
   where coalesce(btrim(guides.content -> 'search' ->> 'title'), '') = ''
      or coalesce(btrim(guides.content -> 'search' ->> 'description'), '') = ''),
  null, 'each of them has its search title and description');

select is(
  (select array_agg(guides.entry_key order by guides.entry_key)
   from public.published_guides(null, 'en') as guides
   where guides.entry_key in ('show-and-tell', 'show-then-tell')),
  array['show-and-tell'], '"Show and tell" is open and the short guide that forwards to it is not');

reset role;

select is(
  (select array_agg(languages.code || ' ' || guides.entry_key)
   from public.languages as languages
   cross join lateral public.published_guides(null, languages.code) as guides
   join opened_guides using (entry_key)
   where languages.code in ('ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt')
     and guides.language_code <> languages.code),
  null, 'the other nine languages keep their own full text');

-- The old sentence and the new one stand side by side, and only once.
create temporary table copies_lines (language_code text, both_sentences text) on commit drop;
insert into copies_lines values
  ('en', 'Copies can stay in our backups for up to 30 days after that. We keep a copy longer only in a few cases, for example when the story was reported or the law requires it.'),
  ('ro', 'Unele copii pot rămâne în copiile noastre de rezervă până la 30 de zile după aceea. Păstrăm o copie mai mult timp doar în câteva cazuri, de exemplu când povestea a fost raportată sau când legea ne obligă.'),
  ('sv', 'Kopior kan ligga kvar i våra säkerhetskopior i upp till 30 dagar efter det. Vi sparar en kopia längre bara i några få fall, till exempel när någon har anmält berättelsen eller när lagen kräver det.'),
  ('nb', 'Kopier kan bli liggende i sikkerhetskopiene våre i opptil 30 dager etter det. Vi beholder en kopi lenger bare i noen få tilfeller, for eksempel når fortellingen er rapportert eller loven krever det.'),
  ('da', 'Kopier kan blive i vores sikkerhedskopier i op til 30 dage efter det. Vi beholder kun en kopi længere i nogle få tilfælde, for eksempel når fortællingen er rapporteret, eller loven kræver det.'),
  ('de', 'Danach können Kopien noch bis zu 30 Tage in unseren Sicherungskopien bleiben. Nur in wenigen Fällen behalten wir eine Kopie länger, zum Beispiel wenn die Geschichte gemeldet wurde oder das Gesetz es verlangt.'),
  ('fr', 'Des copies peuvent rester dans nos sauvegardes jusqu’à 30 jours après. Nous gardons une copie plus longtemps dans quelques cas seulement, par exemple quand l’histoire a été signalée ou quand la loi l’exige.'),
  ('es', 'Puede haber copias en nuestras copias de seguridad hasta 30 días después. Solo conservamos una copia más tiempo en unos pocos casos, por ejemplo cuando la historia fue denunciada o cuando la ley lo exige.'),
  ('it', 'Dopo, delle copie possono restare nei nostri backup fino a 30 giorni. Conserviamo una copia più a lungo solo in pochi casi, per esempio quando la storia è stata segnalata o quando lo richiede la legge.'),
  ('pt', 'Depois disso, cópias podem ficar nos nossos backups por até 30 dias. Guardamos uma cópia por mais tempo só em poucos casos, por exemplo quando a história foi denunciada ou quando a lei exige.');

select is(
  (select array_agg(lines.language_code) from copies_lines as lines
   where not exists (
     select 1 from public.published_guides(null, lines.language_code) as guides
     where guides.entry_key = 'keeping-the-work-yours' and guides.language_code = lines.language_code
       and length(guides.content::text) - length(replace(guides.content::text, lines.both_sentences, ''))
         = length(lines.both_sentences))),
  null, '"Copyright for writers" says in all ten languages when a copy stays longer');

/* ---------- 2. What staff find in the history ---------- */

select is(
  (select array_agg(versions.entry_key) from public.cms_versions as versions
   join opened_guides using (entry_key)
   where versions.content_kind = 'guide' and versions.language_code = 'en'
     and versions.status = 'published' and versions.show_from > public.romania_today()),
  null, 'none of them has a version left that waits for a day');

select is(
  (select array_agg(opened.entry_key) from opened_guides as opened
   where not exists (
     select 1 from public.cms_versions as versions
     where versions.content_kind = 'guide' and versions.entry_key = opened.entry_key
       and versions.language_code = 'en' and versions.status = 'published'
       and versions.content -> 'steps' -> 0 ->> 'heading' <> opened.first_heading)),
  null, 'the older short text of each guide is still there, so staff can put it back');

select is(
  (select array_agg(live.entry_key) from public.cms_live_versions('guide') as live
   join opened_guides using (entry_key)
   where live.language_code = 'en' and cardinality(public.cms_content_problems(live)) > 0),
  null, 'every open text passes the checks Publish runs, its links included');

select * from finish();
rollback;
