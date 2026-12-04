/*
 * Migration: the website's questions say only what the published Terms and Privacy notice say
 * (bundle FAQ-LEGAL-1; Robert, 4 Dec 2026, approving the corrected wording in the doc
 * "Legal: FAQ answers checked against the legal pages", section "Corrected wording").
 *
 * Why: five of the eight seeded questions (S1-E11-12) promised things the live legal pages and
 * Robert's decisions of 2 to 4 Dec no longer say: anyone 13 or over can join, sponsors pay for
 * the site, a supporter plan, ads chosen by the page for everyone. The FAQ is where most people
 * read the rules, so a gap is a misleading claim under consumer law (Directive 2005/29/EC arts 6
 * and 7; Law 363/2007 in Romania).
 * What it does, in English and Romanian:
 *   1. publishes a new version of the eight questions, in the doc's order: Is it free?, Who owns
 *      a story?, Are stories used to train AI? (new, legal wording), Who can join?, How do you
 *      check age?, How do you keep people safe?, Are there ads?, What is a class space?;
 *   2. takes "Can readers support writers?" down (a removal version; staff can still restore it);
 *   3. schedules "Is it free?" again from 1 Jan 2027, so the 31 Dec 2026 offer line drops by itself;
 *   4. on the About us page: "Who can join?" takes the first two sentences of answer 4, and the
 *      Romanian ads line says "spațiile de clasă" like the questions.
 * Staff edits win: a question gets a new version only while its live version is still a seeded
 * one (user_id null), the new question only when it has no version yet, and the About us page
 * changes only where the exact seeded words are still there. Running it twice changes nothing.
 * The questions stay visible text, so the FAQPage structured data (G5b) still matches the page.
 * The rule behind it, and the promise register that keeps it true, are in
 * content/legal/promises.json and docs/definition-of-done.md (Privacy).
 * Who reads the result: the home page and Help through website_content('question', ...), and
 * the About us page (/about).
 */

/**
 * pg_temp.publish_faq_question: publishes one question in one language from a given day, unless
 * staff have already written their own version of it.
 * A temporary function, gone when the migration's session ends.
 * Inputs: the entry key, the language, the content and the first day it shows.
 * It publishes when the question has no version at all in that language, or when its live version
 * is a seeded one (user_id null); words already live, or already set for that day, are skipped.
 * Errors: none of its own; the cms_versions checks refuse content that breaks a question's limits.
 */
create or replace function pg_temp.publish_faq_question(question_key text, question_language text,
  question_content jsonb, first_day date)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select 'question', question_key, null, question_language, question_content, 'published',
    first_day, clock_timestamp()
  where (
      -- A brand-new question: nothing exists for it in this language yet.
      not exists (
        select 1 from public.cms_versions as existing
        where existing.content_kind = 'question' and existing.entry_key = question_key
          and existing.language_code = question_language)
      -- A seeded question nobody has edited: its live version has no staff author.
      or exists (
        select 1 from public.cms_live_versions('question') as live
        where live.entry_key = question_key and live.language_code = question_language
          and live.market_code is null and live.user_id is null)
    )
    -- Running the migration again changes nothing: the words are already live, or already
    -- published for that day.
    and not exists (
      select 1 from public.cms_live_versions('question') as live
      where live.entry_key = question_key and live.language_code = question_language
        and live.market_code is null and live.content = question_content)
    and not exists (
      select 1 from public.cms_versions as same
      where same.content_kind = 'question' and same.entry_key = question_key
        and same.language_code = question_language and same.show_from = first_day
        and same.content = question_content and not same.is_removal);
$$;

/* ---------- 1. The eight questions, from today ---------- */

-- Each question: its key, its place, whether it is legal wording (S1-E11-12 criterion 6), and the
-- English and Romanian question and answer, word for word from the approved doc ({{productName}}
-- stands for the brand, which the page fills in).
with questions (question_key, position, is_legal, question_en, answer_en, question_ro, answer_ro) as (
  values
  ('is-it-free', 1, false,
   $t$Is {{productName}} free?$t$,
   $t$Yes. Reading, writing and commenting are free, and they stay free. Paid plans with extra tools come later; nobody can buy one yet. Everyone who joins by 31 December 2026 gets Pro free for 12 months (24 months through an invitation link), with no card and no charge afterwards.$t$,
   $t$E {{productName}} gratuit?$t$,
   $t$Da. Cititul, scrisul și comentariile sunt gratuite și rămân gratuite. Abonamentele plătite, cu unelte în plus, vin mai târziu; deocamdată nu se poate cumpăra niciunul. Cine se înscrie până pe 31 decembrie 2026 primește Pro gratuit 12 luni (24 de luni prin link de invitație), fără card și fără nicio plată după aceea.$t$),
  ('who-owns-my-story', 2, false,
   $t$Who owns a story?$t$,
   $t$The writer. Writers keep every right to their work. Publishing here only lets {{productName}} show it to readers, and that permission ends when the work is deleted. Writers can publish it anywhere else too.$t$,
   $t$Cui îi aparține o poveste?$t$,
   $t$Scriitorului. Scriitorul își păstrează toate drepturile. Publicarea aici îi permite lui {{productName}} doar să o arate cititorilor, iar permisiunea se încheie când opera e ștearsă. Scriitorul o poate publica și oriunde altundeva.$t$),
  ('ai-training', 3, true,
   $t$Are stories used to train AI?$t$,
   $t$No. We don't use stories to train AI, and we don't sell them or give them to anyone to do so. We also tell AI crawlers, in the machine-readable form the law recognises, that nothing here may be used for training.$t$,
   $t$Sunt folosite poveștile ca să antreneze AI?$t$,
   $t$Nu. Nu folosim poveștile ca să antrenăm AI și nu le vindem sau le dăm nimănui în acest scop. Le spunem și roboților de AI, în forma citibilă automat pe care o recunoaște legea, că nimic de aici nu poate fi folosit pentru antrenare.$t$),
  ('who-can-join', 4, true,
   $t$Who can join?$t$,
   $t$Anyone 18 or over, from any country, without an invitation. Under-18s can join once the age check is ready. The minimum age will then be 13, and younger members may need a parent or guardian to agree first, depending on the country they live in.$t$,
   $t$Cine se poate înscrie?$t$,
   $t$Oricine are cel puțin 18 ani, din orice țară, fără invitație. Cei sub 18 ani se vor putea înscrie când verificarea vârstei e gata. Atunci vârsta minimă va fi 13 ani, iar membrii mai tineri pot avea nevoie de acordul unui părinte sau tutore, în funcție de țara în care locuiesc.$t$),
  ('age-check', 5, true,
   $t$How do you check age?$t$,
   $t$At sign-up you give the year of birth, and the month only if the year leaves the age unclear. We never ask for a full date of birth or a photo.$t$,
   $t$Cum verificați vârsta?$t$,
   $t$La înscriere spui anul nașterii și luna doar dacă anul nu arată clar vârsta. Nu cerem niciodată data completă a nașterii sau o fotografie.$t$),
  ('keeping-safe', 6, true,
   $t$How do you keep people safe?$t$,
   $t$A person on the {{productName}} team reads every report, decides what happens and says why. Anyone can [report something](/report), even without an account. Every story has a rating, and nobody sees a story rated above their age. When under-18s can join, adults will never be able to message anyone under 16, and 16 and 17-year-olds choose whether adults can message them.$t$,
   $t$Cum aveți grijă de siguranță?$t$,
   $t$Un om din echipa {{productName}} citește fiecare raportare, decide ce se întâmplă și spune de ce. Oricine poate [raporta ceva](/report), chiar și fără cont. Fiecare poveste are o clasificare și nimeni nu vede o poveste pentru o vârstă mai mare decât a lui. Când cei sub 18 ani se vor putea înscrie, adulții nu vor putea trimite niciodată mesaje cuiva sub 16 ani, iar cei de 16 și 17 ani aleg dacă adulții le pot scrie.$t$),
  ('how-do-ads-work', 7, false,
   $t$Are there ads?$t$,
   $t$Not yet. When ads start, they will never be personalised, never inside a story's text and never in class spaces.$t$,
   $t$Sunt reclame?$t$,
   $t$Încă nu. Când vor începe, reclamele nu vor fi niciodată personalizate, nu vor apărea niciodată în textul unei povești și niciodată în spațiile de clasă.$t$),
  ('class-space', 8, false,
   $t$What is a class space?$t$,
   $t$A private space for one school class. A teacher with a Teacher badge creates it and shares an invite code; only students with the code can see it. Nothing in it shows on the public site, and it never has ads or sponsors. Students can join once under-18s can sign up.$t$,
   $t$Ce e un spațiu de clasă?$t$,
   $t$Un spațiu privat pentru o singură clasă. Un profesor cu insigna Profesor îl creează și dă elevilor un cod de invitație; doar cei cu codul îl pot vedea. Nimic din el nu apare pe site-ul public și nu are niciodată reclame sau sponsori. Elevii se pot alătura când cei sub 18 ani se vor putea înscrie.$t$)
)
select pg_temp.publish_faq_question(questions.question_key, versions.language_code,
  jsonb_build_object('question', versions.question, 'answer', versions.answer,
    'position', questions.position, 'showOn', 'both', 'isLegal', questions.is_legal),
  public.romania_today())
from questions
cross join lateral (
  values ('en', questions.question_en, questions.answer_en), ('ro', questions.question_ro, questions.answer_ro)
) as versions (language_code, question, answer);

/* ---------- 2. "Can readers support writers?" is taken down ---------- */

-- A published removal from today hides it (admin_remove_cms_entry() does the same); its earlier
-- versions stay, so staff can restore it once payments to writers exist.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, is_removal, show_from,
   published_at)
select 'question', live.entry_key, null, live.language_code, '{}'::jsonb, 'published', true,
  public.romania_today(), clock_timestamp()
from public.cms_live_versions('question') as live
where live.entry_key = 'supporting-writers' and live.market_code is null;

/* ---------- 3. "Is it free?" from 1 Jan 2027, without the offer line ---------- */

-- The Pro offer is for people who join by 31 Dec 2026 (Robert, 2 Dec 2026), so from 1 Jan 2027
-- (00:00 Romanian time, the CMS "show from") the answer loses that sentence by itself.
select pg_temp.publish_faq_question('is-it-free', 'en', jsonb_build_object(
    'question', 'Is {{productName}} free?',
    'answer', 'Yes. Reading, writing and commenting are free. Paid plans with extra tools come later; nobody can buy one yet.',
    'position', 1, 'showOn', 'both', 'isLegal', false),
  date '2027-01-01');
select pg_temp.publish_faq_question('is-it-free', 'ro', jsonb_build_object(
    'question', 'E {{productName}} gratuit?',
    'answer', 'Da. Cititul, scrisul și comentariile sunt gratuite. Abonamentele plătite, cu unelte în plus, vin mai târziu; deocamdată nu se poate cumpăra niciunul.',
    'position', 1, 'showOn', 'both', 'isLegal', false),
  date '2027-01-01');

drop function pg_temp.publish_faq_question(text, text, jsonb, date);

/* ---------- 4. The About us page ---------- */

/**
 * pg_temp.swap_about_words: replaces one exact piece of text in the seeded About us versions
 * (the same steps as in signup2_about_us_who_can_join).
 * Inputs: the words as they are now and the new words; neither holds a quote mark or a backslash.
 * Errors: none of its own; a version with no match is left alone.
 */
create or replace function pg_temp.swap_about_words(seeded_words text, new_words text)
returns void
language sql
as $$
  update public.landing_page_versions about_version
  set content = replace(about_version.content::text, seeded_words, new_words)::jsonb,
      updated_at = now()
  from public.landing_pages about_page
  where about_page.id = about_version.page_id
    and about_page.slug = 'about'
    and about_version.user_id is null
    and strpos(about_version.content::text, seeded_words) > 0;
$$;

-- "Who can join?": the first two sentences of the questions' answer 4.
select pg_temp.swap_about_words(
  'Anyone 18 or over, from any country, with no invitation.',
  'Anyone 18 or over, from any country, without an invitation. Under-18s can join once the age check is ready.'
);
select pg_temp.swap_about_words(
  'Oricine are 18 ani sau peste, din orice țară, fără invitație.',
  'Oricine are cel puțin 18 ani, din orice țară, fără invitație. Cei sub 18 ani se vor putea înscrie când verificarea vârstei e gata.'
);

-- The ads line: English already says it (ADS-2); Romanian takes the questions' "spațiile de clasă".
select pg_temp.swap_about_words(
  'Reclamele nu sunt niciodată personalizate și nu apar în spațiile claselor.',
  'Reclamele nu sunt niciodată personalizate și nu apar în spațiile de clasă.'
);

drop function pg_temp.swap_about_words(text, text);
