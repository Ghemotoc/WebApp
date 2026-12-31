/**
 * Migration OFFER-1: the early-member offer runs until 31 January 2027.
 *
 * Why: Robert moved the end of the offer "join and get Pro free for 12 months" from 31 December
 * 2026 to 31 January 2027 (12 Dec 2026, 05:48 UTC, DESIGN canvas V61). Invitation-link joiners keep
 * their 24 months. Terms and Privacy notice 1.1 (LEGAL, PR #843) say "join by 31 January 2027", so
 * this migration ships after them and the website never promises more than the legal pages
 * (FAQ-LEGAL-1).
 *
 * What it changes:
 *   1. settings.pro_early_member_until: 1 February 2027, 00:00 Romanian time (was 1 January).
 *      finish_sign_up()'s Pro step reads it, so anyone who joins until then gets the 12 months.
 *      src/features/auth/lib/earlyMemberOffer.ts holds the same moment for the sign-up line.
 *   2. The join prompt's seeded promotion line (board A19): "Join by 31 January", ending at
 *      23:59 Stockholm time on 31 January 2027. Only the seeded rows change: a line staff wrote
 *      or edited stays as they left it.
 *   3. The FAQ takes CONTENT's ten answers (copy doc "Website: landing pages", tab "Page:
 *      Questions (FAQ)", 12 Dec 2026): "Is it free?" names 31 January 2027 and that every member
 *      gets Premium until payments start; "Can I read without an account?" and "What do Pro and
 *      Premium add?" are new (places 9 and 10). The version of "Is it free?" without the offer
 *      line, scheduled for 1 January 2027, now starts on 1 February 2027 and keeps the Premium
 *      line. Staff edits win (only versions with no user_id change).
 *   4. The FAQ "Who can join?" and "How do you check age?" follow Terms 1.0 (full date of birth,
 *      the age depends on the country, UK/AU/BR wait for the age check), in LEGAL's words.
 *   5. The About us page's "Who can join?" says the same.
 * Who reads the result: finish_sign_up(), join_prompt_now(), website_content('question', ...).
 * Guarded by supabase/tests/database/419, 461, 462, 465 and 491.
 */

/* ---------- 1. The Pro offer's end ---------- */

update public.settings
set value = '"2027-02-01T00:00:00+02:00"'::jsonb
where key = 'pro_early_member_until'
  -- Only while it still holds the first end: a date staff set by hand stays.
  and value = '"2027-01-01T00:00:00+02:00"'::jsonb;

/* ---------- 2. The join prompt's promotion line ---------- */

update public.join_prompt_promotions
set words = case language_code
      when 'en' then 'Join by 31 January: Pro free for 12 months.'
      when 'ro' then 'Intră până pe 31 ianuarie: Pro gratuit 12 luni.'
    end,
    ends_at = timestamp '2027-01-31 23:59:00' at time zone 'Europe/Stockholm'
where (language_code, words) in (
    ('en', 'Join by 31 December: Pro free for 12 months.'),
    ('ro', 'Intră până pe 31 decembrie: Pro gratuit 12 luni.'))
  and ends_at = timestamp '2026-12-31 23:59:00' at time zone 'Europe/Stockholm';

/* ---------- 3. The FAQ: CONTENT's ten answers ---------- */

/**
 * pg_temp.publish_faq_question: publishes one question in one language from today, unless staff
 * have already written their own version of it (the same steps as in faqlegal1_faq_answers).
 * A temporary function, gone when the migration's session ends.
 * Inputs: the entry key, the language and the content.
 * It publishes when the question has no version yet in that language, or when its live version
 * is a seeded one (user_id null); words already live are skipped, so running it twice changes
 * nothing.
 * Errors: none of its own; the cms_versions checks refuse content that breaks a question's limits.
 */
create or replace function pg_temp.publish_faq_question(question_key text, question_language text,
  question_content jsonb)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select 'question', question_key, null, question_language, question_content, 'published',
    public.romania_today(), clock_timestamp()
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
    -- The same words are already live: nothing to do.
    and not exists (
      select 1 from public.cms_live_versions('question') as live
      where live.entry_key = question_key and live.language_code = question_language
        and live.market_code is null and live.content = question_content);
$$;

-- CONTENT's answers, word for word ({{productName}} stands for the brand, which the page fills
-- in), with two exceptions: "Who can join?" and "How do you check age?" keep LEGAL's wording
-- (section 4, which follows Terms 1.0), and "How do you keep people safe?" keeps its link to the
-- report form. "What do Pro and Premium add?" gets its "See plans" link once the plans page
-- exists (PLANS-1). Answer first, no fixed joining age, no "no card" (AGEFREE-1).
with questions (question_key, position, is_legal, question_en, answer_en, question_ro, answer_ro) as (
  values
  ('is-it-free', 1, false,
   $t$Is {{productName}} free?$t$,
   $t$Yes. Reading, writing and commenting are free. Paid plans are coming soon. Until then, every member gets Premium. Join by 31 January 2027 and get Pro free for 12 months. Invite-link joiners get 24.$t$,
   $t$E {{productName}} gratuit?$t$,
   $t$Da. Cititul, scrisul și comentariile sunt gratuite. Abonamentele plătite vin în curând. Până atunci, fiecare membru are Premium. Te înscrii până pe 31 ianuarie 2027 și ai Pro gratuit 12 luni. Cine a intrat cu link de invitație are 24.$t$),
  ('who-owns-my-story', 2, false,
   $t$Who owns a story?$t$,
   $t$The writer. Writers keep every right. Publishing here only lets {{productName}} show the story to readers, and that permission ends when the story is deleted. Writers can publish it anywhere else too.$t$,
   $t$Cui îi aparține o poveste?$t$,
   $t$Scriitorului. Scriitorul păstrează toate drepturile. Publicarea aici îi permite lui {{productName}} doar să arate povestea cititorilor, iar permisiunea se încheie când povestea e ștearsă. Scriitorul o poate publica și oriunde altundeva.$t$),
  ('ai-training', 3, true,
   $t$Are stories used to train AI?$t$,
   $t$No. We never use stories to train AI, and we never sell or give them to anyone for it. The site also tells AI crawlers, in the machine-readable form the law recognises, that nothing here may be used for training.$t$,
   $t$Sunt folosite poveștile ca să antreneze AI?$t$,
   $t$Nu. Nu folosim niciodată poveștile ca să antrenăm AI și nu le vindem sau le dăm nimănui în acest scop. Site-ul le spune și roboților de AI, în forma citibilă automat recunoscută de lege, că nimic de aici nu poate fi folosit pentru antrenare.$t$),
  ('keeping-safe', 6, true,
   $t$How do you keep people safe?$t$,
   $t$A person on the {{productName}} team reads every report, decides what happens and says why. Anyone can [report something](/report), even without an account. Every story has a rating, and nobody sees a story rated above their age. Adults can never message anyone under 16. Members aged 16 and 17 choose whether adults can message them.$t$,
   $t$Cum aveți grijă de siguranță?$t$,
   $t$Un om din echipa {{productName}} citește fiecare raportare, decide ce se întâmplă și spune de ce. Oricine poate [raporta ceva](/report), chiar și fără cont. Fiecare poveste are o clasificare și nimeni nu vede o poveste pentru o vârstă mai mare decât a lui. Adulții nu pot trimite niciodată mesaje cuiva sub 16 ani. Membrii de 16 și 17 ani aleg dacă adulții le pot scrie.$t$),
  ('how-do-ads-work', 7, false,
   $t$Are there ads?$t$,
   $t$Not right now. When ads start, they are never personalised, never inside a story's text and never in class spaces.$t$,
   $t$Sunt reclame?$t$,
   $t$Nu acum. Când vor începe, reclamele nu vor fi niciodată personalizate, nu vor apărea niciodată în textul unei povești și niciodată în spațiile de clasă.$t$),
  ('class-space', 8, false,
   $t$What is a class space?$t$,
   $t$A private space for one school class. The teacher shares an invite code, and only pupils with the code can see it. Nothing in it shows on the public site, and it never has ads or sponsors. Schools pay for class spaces. Write to us to set one up.$t$,
   $t$Ce e un spațiu de clasă?$t$,
   $t$Un spațiu privat pentru o singură clasă. Profesorul dă un cod de invitație și doar elevii cu codul îl pot vedea. Nimic din el nu apare pe site-ul public și nu are niciodată reclame sau sponsori. Școlile plătesc spațiile de clasă. Scrie-ne ca să pornești unul.$t$),
  ('read-without-account', 9, false,
   $t$Can I read without an account?$t$,
   $t$Yes. Open any public chapter, no account needed. Join free to comment, follow writers and keep a library.$t$,
   $t$Pot citi fără cont?$t$,
   $t$Da. Deschizi orice capitol public, fără cont. Te înscrii gratuit ca să comentezi, să urmărești scriitori și să ai o bibliotecă.$t$),
  ('pro-and-premium', 10, false,
   $t$What do Pro and Premium add?$t$,
   $t$More room to read and write: more reading lists, longer version history, chapters saved for offline reading and fuller story stats. Premium has no ads and no limits.$t$,
   $t$Ce aduc Pro și Premium?$t$,
   $t$Mai mult loc pentru citit și scris: mai multe liste de lectură, istoric al versiunilor mai lung, capitole salvate pentru citit offline și statistici mai complete. Premium nu are reclame și nici limite.$t$)
)
select pg_temp.publish_faq_question(questions.question_key, versions.language_code,
  jsonb_build_object('question', versions.question, 'answer', versions.answer,
    'position', questions.position, 'showOn', 'both', 'isLegal', questions.is_legal))
from questions
cross join lateral (
  values ('en', questions.question_en, questions.answer_en), ('ro', questions.question_ro, questions.answer_ro)
) as versions (language_code, question, answer);

drop function pg_temp.publish_faq_question(text, text, jsonb);

-- Step 3b: the answer without the offer line (faqlegal1, scheduled for 1 January 2027) now starts
-- the day after the offer ends and keeps the Premium line of answer 1. It hasn't gone live yet,
-- so changing it changes nothing a visitor has seen.
update public.cms_versions
set show_from = date '2027-02-01',
    content = jsonb_set(content, array['answer'], to_jsonb(case language_code
      when 'en' then 'Yes. Reading, writing and commenting are free. Paid plans are coming soon. Until then, every member gets Premium.'
      when 'ro' then 'Da. Cititul, scrisul și comentariile sunt gratuite. Abonamentele plătite vin în curând. Până atunci, fiecare membru are Premium.'
    end))
where content_kind = 'question'
  and entry_key = 'is-it-free'
  and status = 'published'
  and show_from = date '2027-01-01'
  -- Changed after the merge, for new databases only (S1-E1-16, Quinn's yes, 31 Dec 2026). A database
  -- built on 1 January 2027 gives its versions "from today" this same date, and this step moved
  -- those too, so the questions came out in the wrong order for that one day. The three conditions
  -- below keep it to the version that faqlegal1 scheduled. The live database ran this file before
  -- the change and doesn't run it again.
  and content ->> 'answer' not like '%Premium%'
  and content ->> 'answer' not like '%12 months%'
  and content ->> 'answer' not like '%12 luni%'
  and language_code in ('en', 'ro')
  and user_id is null;

/* ---------- 4. "Who can join?" and "How do you check age?" follow Terms 1.0 ---------- */

-- Since the switch-over (Terms 1.0, DOB-1) under-18s join on their full date of birth outside
-- the UK, Australia and Brazil, where sign-up waits for the age check. The seeded answers still
-- said "Anyone 18 or over" and "year of birth" (found while building OFFER-1). Wording from LEGAL,
-- 12 Dec 2026, 06:01 UTC, following Terms 1.0/1.1: no fixed age, no "no card" (AGEFREE-1). Both
-- stay marked as legal wording.

/**
 * pg_temp.set_live_answer: publishes, from today, a new version of one seeded FAQ answer.
 * A temporary function, gone when the migration's session ends.
 * Inputs: the entry key, the language, the exact answer it holds now and the new answer.
 * It publishes only while the live version is a seeded one (user_id null) whose answer is still
 * exactly the old one, so staff edits win and running it twice changes nothing.
 * Errors: none of its own; the cms_versions checks refuse content that breaks an entry's limits.
 */
create or replace function pg_temp.set_live_answer(wanted_key text, wanted_language text,
  old_answer text, new_answer text)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select live.content_kind, live.entry_key, live.market_code, live.language_code,
    jsonb_set(jsonb_set(live.content, array['answer'], to_jsonb(new_answer)),
      array['isLegal'], 'true'::jsonb),
    'published', public.romania_today(), clock_timestamp()
  from public.cms_live_versions('question') as live
  where live.entry_key = wanted_key
    and live.language_code = wanted_language
    and live.user_id is null
    and live.content ->> 'answer' = old_answer;
$$;

select pg_temp.set_live_answer('who-can-join', 'en',
  $t$Anyone 18 or over, from any country, without an invitation. Under-18s can join once the age check is ready. The minimum age depends on the country you live in, and younger members may need a parent or guardian to agree first.$t$,
  $t$Anyone old enough for the country they live in, without an invitation. The minimum age depends on the country (Ages by country, in the Terms), and below your country's age for consent a parent or guardian has to agree first. Sign-up from the UK, Australia and Brazil opens once the age check is ready there.$t$);
select pg_temp.set_live_answer('who-can-join', 'ro',
  $t$Oricine are cel puțin 18 ani, din orice țară, fără invitație. Cei sub 18 ani se vor putea înscrie când verificarea vârstei e gata. Vârsta minimă depinde de țara în care locuiești, iar membrii mai tineri pot avea nevoie de acordul unui părinte sau tutore.$t$,
  $t$Oricine are vârsta potrivită pentru țara în care locuiește, fără invitație. Vârsta minimă depinde de țară („Vârste pe țări”, în Termeni), iar sub vârsta de acord din țara ta trebuie să fie de acord întâi un părinte sau tutore. Înscrierea din Regatul Unit, Australia și Brazilia se deschide când verificarea vârstei e gata acolo.$t$);
select pg_temp.set_live_answer('age-check', 'en',
  $t$At sign-up you give the year of birth, and the month only if the year leaves the age unclear. We never ask for a full date of birth or a photo.$t$,
  $t$At sign-up you give your full date of birth. It must be true: a false date of birth closes the account. Nobody else on {{productName}} sees it. In the UK, Australia and Brazil the law asks for a real age check, so sign-up there opens once it's ready: a quick face check by Didit, or a document. If a check doesn't match the date of birth, we ask for proof of age and a person decides.$t$);
select pg_temp.set_live_answer('age-check', 'ro',
  $t$La înscriere spui anul nașterii și luna doar dacă anul nu arată clar vârsta. Nu cerem niciodată data completă a nașterii sau o fotografie.$t$,
  $t$La înscriere îți dai data completă a nașterii. Trebuie să fie adevărată: o dată a nașterii falsă închide contul. Nimeni altcineva de pe {{productName}} nu o vede. În Regatul Unit, Australia și Brazilia legea cere o verificare reală a vârstei, așa că înscrierea de acolo se deschide când e gata: o verificare rapidă a feței prin Didit sau un document. Dacă o verificare nu se potrivește cu data nașterii, îți cerem o dovadă a vârstei, iar un om decide.$t$);

drop function pg_temp.set_live_answer(text, text, text, text);

/* ---------- 5. The About us page's "Who can join?" ---------- */

/**
 * pg_temp.swap_about_words: replaces one exact piece of text in the seeded About us versions
 * (the same steps as in faqlegal1_faq_answers). A version staff saved, or one where the words
 * are gone, is left alone. Neither text holds a double quote or a backslash, so the JSON stays
 * valid.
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

select pg_temp.swap_about_words(
  'Anyone 18 or over, from any country, without an invitation. Under-18s can join once the age check is ready.',
  'Anyone old enough for the country they live in, without an invitation. The minimum age depends on the country (Ages by country, in the Terms), and below your country''s age for consent a parent or guardian has to agree first. Sign-up from the UK, Australia and Brazil opens once the age check is ready there.');
select pg_temp.swap_about_words(
  'Oricine are cel puțin 18 ani, din orice țară, fără invitație. Cei sub 18 ani se vor putea înscrie când verificarea vârstei e gata.',
  'Oricine are vârsta potrivită pentru țara în care locuiește, fără invitație. Vârsta minimă depinde de țară („Vârste pe țări”, în Termeni), iar sub vârsta de acord din țara ta trebuie să fie de acord întâi un părinte sau tutore. Înscrierea din Regatul Unit, Australia și Brazilia se deschide când verificarea vârstei e gata acolo.');

drop function pg_temp.swap_about_words(text, text);
