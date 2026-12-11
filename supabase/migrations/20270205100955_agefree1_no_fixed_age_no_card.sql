/*
 * Migration: the website names no fixed joining age and no "no card" line
 * (bundle AGEFREE-1; Robert, 10 Dec 2026, 10:41 UTC: "remove no card needed and from 13 from
 * wherever it's publicly available, because some countries is not 13, it's 15 or 16").
 *
 * Why: the minimum age to join differs by country (13, 15 or 16, set per market in
 * public.markets), so a page that says "from 13" promises something that isn't true everywhere.
 * Robert also wants the "no card" line gone from public copy.
 * What it does, in English and Romanian, only on live website copy (the CMS):
 *   1. "Is it free?" (FAQ) drops "no card and" from the Pro offer line. The version already
 *      scheduled for 1 Jan 2027 has no offer line, so it is untouched;
 *   2. "Who can join?" (FAQ) drops "The minimum age will then be 13" and says the minimum age
 *      depends on the country;
 *   3. the help page "Download data and stories" drops "from 13".
 * How: each change publishes a new version from today with only that sentence replaced; every
 * other field (the question, its place, isLegal, the help page's title and section) is copied
 * from the live version. Staff edits win: a live version written by staff (user_id not null) is
 * left alone. A live version that no longer holds the old words is left alone too, so running
 * the migration twice changes nothing.
 * The interface text with the same words (guides join line, legal centre lead, sign-up refusal)
 * changes in the ro and en locale files in the same pull request.
 * Who reads the result: the home page and Help through website_content('question', ...), and
 * /help/how-to-download-data through website_content('help_page', ...).
 * Guarded by supabase/tests/database/465-no-fixed-joining-age.test.sql.
 */

/**
 * pg_temp.replace_live_words: publishes, from today, a new version of one live website entry
 * with one exact passage of one text field replaced.
 * A temporary function, gone when the migration's session ends.
 * Inputs: the content kind ('question', 'help_page'), the entry key, the language, the field
 * inside the content ('answer', 'body'), the exact old words and the new words.
 * It publishes only when the live version is a seeded one (user_id null) and its field still
 * holds the old words; otherwise it does nothing. The new version keeps the live version's
 * market, so a help page for the Romanian market stays one.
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

/* ---------- 1. "Is it free?": no "no card" ---------- */

select pg_temp.replace_live_words('question', 'is-it-free', 'en', 'answer',
  'with no card and no charge afterwards.',
  'with no charge afterwards.');
select pg_temp.replace_live_words('question', 'is-it-free', 'ro', 'answer',
  'fără card și fără nicio plată după aceea.',
  'fără nicio plată după aceea.');

/* ---------- 2. "Who can join?": the minimum age depends on the country ---------- */

-- Terms section 1 ("Who can join") keeps the legal detail; the answer only says the age varies.
select pg_temp.replace_live_words('question', 'who-can-join', 'en', 'answer',
  'The minimum age will then be 13, and younger members may need a parent or guardian to agree first, depending on the country they live in.',
  'The minimum age depends on the country you live in, and younger members may need a parent or guardian to agree first.');
select pg_temp.replace_live_words('question', 'who-can-join', 'ro', 'answer',
  'Atunci vârsta minimă va fi 13 ani, iar membrii mai tineri pot avea nevoie de acordul unui părinte sau tutore, în funcție de țara în care locuiesc.',
  'Vârsta minimă depinde de țara în care locuiești, iar membrii mai tineri pot avea nevoie de acordul unui părinte sau tutore.');

/* ---------- 3. Help › Download data and stories: no "from 13" ---------- */

select pg_temp.replace_live_words('help_page', 'how-to-download-data', 'en', 'body',
  'You can take everything with you at any time, from 13.',
  'You can take everything with you at any time.');
select pg_temp.replace_live_words('help_page', 'how-to-download-data', 'ro', 'body',
  'Poți lua totul cu tine oricând, de la 13 ani.',
  'Poți lua totul cu tine oricând.');

drop function pg_temp.replace_live_words(text, text, text, text, text, text);
