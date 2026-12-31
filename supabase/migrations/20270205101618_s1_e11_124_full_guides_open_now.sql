/*
 * Migration: the nineteen full English writing guides that waited for a Friday open now
 * (S1-E11-124; epic S1-E11).
 *
 * Why: the other nine languages already show the full guides, and English readers still got the
 * thin older ones until each guide's Friday. Robert, 28 Dec 2026, 10:48 UTC: "let's re-update them so
 * we don't have the short ones anymore".
 * What it does: the texts are in the database already, published with a later first day (migrations
 * s1_e11_60, s1_e11_67 and s1_e11_116). Their first day becomes today in Romania.
 * One sentence is new: "Copyright for writers" says in all ten languages that a copy may stay longer
 * than 30 days in a few cases, because Terms 1.3 say so (Laura, LEGAL, 28 Dec 2026).
 * Why the waiting versions move, instead of a copy being added: a version left on its Friday would
 * take the place of anything staff publish before that day.
 * What stays: the older short texts, in the history, so staff can put one back; a version that staff
 * planned for another day; "Show and tell" with its forward and "Keeping a character consistent",
 * which are open already. A text without the sentence about
 * backups, because staff changed it, is left alone and named in the log. Running it again changes nothing.
 * Who reads the result: cms_live_versions(), so published_guides() for /guides, the search title and
 * description of each page, and the sitemap (src/features/guides/).
 * Guarded by supabase/tests/database/718-full-guides-open-now.test.sql.
 */

/* ---------- 1. The guides and the Fridays they waited for ---------- */

create temporary table waiting_guides (entry_key text primary key, first_day date not null);
insert into waiting_guides (entry_key, first_day) values
  ('writing-dialogue', '2027-01-01'),
  ('how-to-start-a-story', '2027-01-08'),
  ('writing-your-first-poem', '2027-01-15'),
  ('making-characters-people-care-about', '2027-01-22'),
  ('your-first-chapter', '2027-02-05'),
  ('story-structure-in-three-parts', '2027-02-12'),
  ('beating-writers-block', '2027-02-19'),
  ('finding-a-story-idea', '2027-02-26'),
  ('endings-that-land', '2027-03-05'),
  ('writing-in-chapters', '2027-03-12'),
  ('hooks-at-the-end-of-a-chapter', '2027-03-19'),
  ('point-of-view', '2027-03-26'),
  ('writing-villains', '2027-04-02'),
  ('goals-conflict-and-stakes', '2027-04-09'),
  ('planning-without-a-plan', '2027-04-16'),
  ('editing-your-own-draft', '2027-04-23'),
  ('giving-and-getting-feedback', '2027-04-30'),
  ('keeping-a-writing-habit', '2027-05-07'),
  ('keeping-the-work-yours', '2027-05-14');

/* ---------- 2. Open them ---------- */

-- Some guides have two or three waiting versions of the same day, because a line was corrected. All
-- of them move, so none is left waiting. The newest one also counts as published now: a short text
-- that starts on the same day (a database built today) then never wins over it.
with waiting as (
  select versions.id,
    row_number() over (partition by versions.entry_key order by versions.published_at desc) = 1 as is_newest
  from public.cms_versions as versions
  join waiting_guides on waiting_guides.entry_key = versions.entry_key
    and waiting_guides.first_day = versions.show_from
  where versions.content_kind = 'guide' and versions.language_code = 'en'
    and versions.status = 'published' and not versions.is_removal
    and versions.show_from > public.romania_today()
)
update public.cms_versions as versions
set show_from = public.romania_today(),
  published_at = case when waiting.is_newest then clock_timestamp() else versions.published_at end
from waiting
where waiting.id = versions.id;

drop table waiting_guides;

/* ---------- 3. The sentence about copies in "Copyright for writers" ---------- */

create temporary table copyright_lines (language_code text primary key, old_words text not null, added_words text not null);
insert into copyright_lines (language_code, old_words, added_words) values
  ('en',
    'Copies can stay in our backups for up to 30 days after that.',
    'We keep a copy longer only in a few cases, for example when the story was reported or the law requires it.'),
  ('ro',
    'Unele copii pot rămâne în copiile noastre de rezervă până la 30 de zile după aceea.',
    'Păstrăm o copie mai mult timp doar în câteva cazuri, de exemplu când povestea a fost raportată sau când legea ne obligă.'),
  ('sv',
    'Kopior kan ligga kvar i våra säkerhetskopior i upp till 30 dagar efter det.',
    'Vi sparar en kopia längre bara i några få fall, till exempel när någon har anmält berättelsen eller när lagen kräver det.'),
  ('nb',
    'Kopier kan bli liggende i sikkerhetskopiene våre i opptil 30 dager etter det.',
    'Vi beholder en kopi lenger bare i noen få tilfeller, for eksempel når fortellingen er rapportert eller loven krever det.'),
  ('da',
    'Kopier kan blive i vores sikkerhedskopier i op til 30 dage efter det.',
    'Vi beholder kun en kopi længere i nogle få tilfælde, for eksempel når fortællingen er rapporteret, eller loven kræver det.'),
  ('de',
    'Danach können Kopien noch bis zu 30 Tage in unseren Sicherungskopien bleiben.',
    'Nur in wenigen Fällen behalten wir eine Kopie länger, zum Beispiel wenn die Geschichte gemeldet wurde oder das Gesetz es verlangt.'),
  ('fr',
    'Des copies peuvent rester dans nos sauvegardes jusqu’à 30 jours après.',
    'Nous gardons une copie plus longtemps dans quelques cas seulement, par exemple quand l’histoire a été signalée ou quand la loi l’exige.'),
  ('es',
    'Puede haber copias en nuestras copias de seguridad hasta 30 días después.',
    'Solo conservamos una copia más tiempo en unos pocos casos, por ejemplo cuando la historia fue denunciada o cuando la ley lo exige.'),
  ('it',
    'Dopo, delle copie possono restare nei nostri backup fino a 30 giorni.',
    'Conserviamo una copia più a lungo solo in pochi casi, per esempio quando la storia è stata segnalata o quando lo richiede la legge.'),
  ('pt',
    'Depois disso, cópias podem ficar nos nossos backups por até 30 dias.',
    'Guardamos uma cópia por mais tempo só em poucos casos, por exemplo quando a história foi denunciada ou quando a lei exige.');

-- Each language gets a new version of the text that is live, with the sentence after the one about
-- backups. The version before it stays in the history. None of these words needs escaping in JSON.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select 'guide', live.entry_key, live.market_code, live.language_code,
  replace(live.content::text, lines.old_words, lines.old_words || ' ' || lines.added_words)::jsonb,
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('guide') as live
join copyright_lines as lines on lines.language_code = live.language_code
where live.entry_key = 'keeping-the-work-yours'
  and strpos(live.content::text, lines.old_words) > 0
  and strpos(live.content::text, lines.added_words) = 0;

-- Name every language that still lacks the sentence, so nobody has to guess.
do $$
declare
  missing_languages text;
begin
  select string_agg(lines.language_code, ', ' order by lines.language_code) into missing_languages
  from copyright_lines as lines
  where not exists (
    select 1 from public.cms_live_versions('guide') as live
    where live.entry_key = 'keeping-the-work-yours' and live.language_code = lines.language_code
      and strpos(live.content::text, lines.added_words) > 0);
  if missing_languages is not null then
    raise warning 'Copyright for writers lacks the sentence about copies in: %', missing_languages;
  end if;
end;
$$;

drop table copyright_lines;
