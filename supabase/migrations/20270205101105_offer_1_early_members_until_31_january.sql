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
 *   3. The FAQ "Is it free?": the live seeded answer now says 31 January 2027, and the version
 *      without the offer line that was scheduled for 1 January 2027 now starts on 1 February 2027.
 *      Staff edits win (only versions with no user_id change).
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

/* ---------- 3. The FAQ "Is it free?" ---------- */

/**
 * pg_temp.replace_live_words: publishes, from today, a new version of one live website entry
 * with one exact passage of one text field replaced (the same steps as in
 * agefree1_no_fixed_age_no_card). A temporary function, gone when the migration's session ends.
 * Inputs: the content kind, the entry key, the language, the field inside the content, the exact
 * old words and the new words. It publishes only when the live version is a seeded one (user_id
 * null) and its field still holds the old words; otherwise it does nothing.
 * Errors: none of its own; the cms_versions checks refuse content that breaks an entry's limits.
 */
create or replace function pg_temp.replace_live_words(wanted_kind text, wanted_key text,
  wanted_language text, field_name text, old_words text, new_words text)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select live.content_kind, live.entry_key, live.market_code, live.language_code,
    -- Step 1: copy the live content and swap only the one passage in the one field.
    jsonb_set(live.content, array[field_name],
      to_jsonb(replace(live.content ->> field_name, old_words, new_words))),
    'published', public.romania_today(), clock_timestamp()
  from public.cms_live_versions(wanted_kind) as live
  where live.entry_key = wanted_key
    and live.language_code = wanted_language
    -- Step 2: staff edits win; only a seeded version nobody has edited changes.
    and live.user_id is null
    -- Step 3: only while the old words are still there (running it twice changes nothing).
    and strpos(live.content ->> field_name, old_words) > 0;
$$;

-- Step 3a: today's answer names the new date.
select pg_temp.replace_live_words('question', 'is-it-free', 'en', 'answer',
  'Everyone who joins by 31 December 2026 gets Pro',
  'Everyone who joins by 31 January 2027 gets Pro');
select pg_temp.replace_live_words('question', 'is-it-free', 'ro', 'answer',
  'Cine se înscrie până pe 31 decembrie 2026 primește Pro',
  'Cine se înscrie până pe 31 ianuarie 2027 primește Pro');

drop function pg_temp.replace_live_words(text, text, text, text, text, text);

-- Step 3b: the answer without the offer line (faqlegal1, scheduled for 1 January 2027) now starts
-- the day after the offer ends. It hasn't gone live yet, so moving its "show from" changes
-- nothing a visitor has seen.
update public.cms_versions
set show_from = date '2027-02-01'
where content_kind = 'question'
  and entry_key = 'is-it-free'
  and status = 'published'
  and show_from = date '2027-01-01'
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
