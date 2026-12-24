-- Database tests for the word lists and the checks before a language opens (story S1-E18-04).
-- What it proves:
-- - every language of the site has both word lists, and an admin can add a word in any of them;
-- - a name refused in one language is refused whatever language the person reads the site in, and
--   names that people really have, or harmless words of another language, are accepted;
-- - a language without word lists, help numbers or checked report texts doesn't open, and the site
--   says which one is missing;
-- - only the owner and admins record the check and see what is missing.
begin;

create extension if not exists pgtap with schema extensions;

select plan(34);

-- This test is about closed languages. The site's own ones opened with S1-E18-22, so they are closed
-- again here, inside the test's transaction.
update public.languages set status = 'closed' where is_interface and code not in ('en', 'ro');
-- They also lose their tag names and the record that the report texts were checked, so the test can
-- show what a language needs before it opens.
delete from public.tag_names where language_code not in ('en', 'ro');
update public.languages set are_report_texts_checked = false where is_interface and code not in ('en', 'ro');
-- The setting that S1-E18-22 added is off again here, so a language needs a moderator who reads it.
update public.feature_flags set is_enabled = false where key in ('case_translation', 'reports_read_in_firefox');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- The hint and the words of an error ("help_numbers_missing: …"), or null when nothing went wrong.
create function pg_temp.refusal_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
  raised_message text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint, raised_message = message_text;
  return raised_hint || ': ' || raised_message;
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- The lists ---------- */

select is((select count(*)::integer from public.languages where is_interface
    and cardinality(public.language_missing_word_lists(code)) > 0), 0,
  'every language of the site has a list for names and a list for the comment nudge');
select throws_ok($$ insert into public.username_word_lists (language, word) values ('xx', 'word') $$,
  '23503', null, 'a list belongs to a language the site knows');
select throws_ok($$ insert into public.comment_nudge_words (language, phrase) values ('xx', 'word') $$,
  '23503', null, 'and so does a nudge phrase');

-- Refused in one language only, so refused for everyone.
select is(public.name_has_listed_word('fisse'), true, 'a word on the Danish list alone is refused');
select is(public.name_has_listed_word('Rovhul99'), true, 'typed without the Danish letters too');
select is(public.name_has_listed_word('xX_Arschl0ch_Xx'), true, 'a digit for a letter doesn''t hide a German word');
select is(public.name_has_listed_word('Enculé'), true, 'a French word is refused with its accent');
select is(public.name_has_listed_word('gilipollas'), true, 'and a Spanish one');
select is(public.name_word_check('00000000-0000-4000-8000-000000000001', 'handle', 'min_fitta'), 'not_allowed',
  'the check of a new username answers "not allowed" for a Swedish word');

-- First names and harmless words that hold or resemble a listed word. The whole test ran on 45,332
-- first names of 50 countries (firstname-database, GNU FDL) on 23 Dec 2026; these are the near ones.
select is((select array_agg(name) from unnest(array[
    'Vlado', 'Marica', 'Lüder', 'YouPing', 'Penelope', 'Horatiu', 'Thora', 'Dominique',
    'Moses', 'Troia', 'Fanny', 'Pippa']) as name where public.name_has_listed_word(name)),
  null, 'first names that come near a listed word are accepted');
select is((select array_agg(name) from unnest(array[
    'sconfitta', 'soffitta', 'reputation', 'disputa', 'minutter', 'bimbo', 'mușchi', 'hora_mare',
    'föder', 'butterfly', 'story_fan', 'first_bite', 'con_amor']) as name
    where public.name_has_listed_word(name)),
  null, 'and so are harmless words of one language that look like a listed word of another');

/* ---------- Adding a word ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select ok(public.admin_add_name_word('sv', 'provord621', 'whole_word') is not null,
  'an admin adds a word to the Swedish list for names');
select ok(public.admin_add_nudge_word('pt', 'frase 621') is not null,
  'and a phrase to the Portuguese nudge list');
select throws_ok($$ select public.admin_add_name_word('hu', 'szo621', 'whole_word') $$, '23514', null,
  'not to a language the site can''t be read in');
select throws_ok($$ select public.admin_add_nudge_word('hu', 'szo621') $$, '23514', null,
  'nor a nudge phrase');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.admin_add_name_word('sv', 'provord622', 'whole_word') $$, '42501', null,
  'a member adds no word');

/* ---------- Who sees what is missing ---------- */

select is((select count(*)::integer from public.language_opening_checks()), 0,
  'a member sees nothing about languages that are not ready');
select throws_ok($$ select public.admin_check_report_texts('da', true) $$, '42501', null,
  'a member can''t record a check');
select throws_ok($$ select public.require_language_safety('da') $$, '42501', null,
  'nobody calls the inner step');
reset role;
set local role anon;
select throws_ok($$ select * from public.language_opening_checks() $$, '42501', null,
  'a visitor can''t ask');
reset role;

/* ---------- Opening Danish ---------- */

-- Everything S1-E11-05 and S1-E18-16 ask for is there: a moderator who reads it, and the names.
-- Denmark's help numbers are taken away, in case a later migration brings them.
delete from public.safety_contacts where country_code = 'DK';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_set_staff_languages('00000000-0000-4000-8000-000000000010', '{ro,en,da}');
select public.admin_save_names('da', (select jsonb_agg(jsonb_build_object('kind', kind, 'key', key,
  'name', 'da ' || left(key, 36))) from public.admin_names_to_write('da') where not is_waiting));

select results_eq($$ select missing_word_lists, countries_without_help, are_report_texts_checked, missing_names
    from public.language_opening_checks() where code = 'da' $$,
  $$ values ('{}'::text[], '{DK}'::text[], false, 0) $$,
  'staff see that Danish lacks the help numbers of Denmark and the check of its report texts');
select is(pg_temp.refusal_of($$ select public.admin_set_language_status('da', 'open') $$),
  'help_numbers_missing: Help numbers are missing for: DK.',
  'Danish can''t open without help numbers, and the site says for which country');

-- An emergency number alone isn't enough.
reset role;
insert into public.safety_contacts (country_code, kind, position, label, phone_number, confidence, last_checked_on)
values ('DK', 'emergency', 1, 'Test 1', '112', 'High', '2026-12-23');
select is(public.language_countries_without_help('da'), '{DK}'::text[],
  'a country needs a child helpline and a hotline beside the emergency number');
insert into public.safety_contacts (country_code, kind, position, label, phone_number, confidence, last_checked_on)
values ('DK', 'child_helpline', 1, 'Test 2', '116111', 'High', '2026-12-23'),
       ('DK', 'csam_hotline', 1, 'Test 3', '116000', 'High', '2026-12-23');
select is(public.language_countries_without_help('da'), '{}'::text[], 'with the three, nothing is missing');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(pg_temp.refusal_of($$ select public.admin_set_language_status('da', 'open') $$),
  'report_texts_unchecked: Nobody checked the report texts in this language yet.',
  'nor before staff checked the report texts');
select is(public.admin_check_report_texts('da', true), true, 'an admin records the check');
reset role;
select ok(exists (select 1 from public.audit_log where action = 'settings.language_report_texts'
    and target_id = 'da' and after_values = '{"checked": true}'), 'which the audit log keeps');

-- Without a word list it still doesn't open.
create temporary table danish_words on commit drop as select * from public.username_word_lists where language = 'da';
delete from public.username_word_lists where language = 'da';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(pg_temp.refusal_of($$ select public.admin_set_language_status('da', 'open') $$),
  'word_lists_missing: This language has no word list for: names.',
  'nor without its word list, and the site says which list');
reset role;
insert into public.username_word_lists select * from danish_words;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_set_language_status('da', 'open'), 'open'::public.language_status,
  'with all of it, Danish opens');
select is(pg_temp.refusal_of($$ select public.admin_check_report_texts('da', false) $$),
  'language_is_open: Close the language first.', 'an open language keeps its check');
select is(public.admin_set_language_status('da', 'closed'), 'closed'::public.language_status, 'closing asks for nothing');
select is(public.admin_check_report_texts('da', false), false, 'then the check can be taken back');
select throws_ok($$ select public.admin_check_report_texts('en', false) $$, '23514', null,
  'English and Romanian need no check');
select throws_ok($$ select public.admin_check_report_texts('xx', true) $$, 'P0002', null,
  'a language the site doesn''t have can''t be checked');

select * from finish();
rollback;
