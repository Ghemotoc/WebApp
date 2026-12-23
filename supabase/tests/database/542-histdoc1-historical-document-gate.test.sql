-- Database tests for HISTDOC-1: classics published as historical documents (board B25; Robert,
-- 18 Dec 2026, 07:02 to 07:07 UTC; acceptance record checked by LEGAL at 07:09 UTC).
-- What it proves:
-- - a historical document sends a visitor no chapter text until they accept its wording for this
--   visit (X-Visitor-Historical); the mature answer never stands in for it;
-- - a signed-in adult accepts once per account per text version (confirm_historical_document()),
--   the row names no work, a second click keeps one row, and a new text version asks again;
-- - the acceptance is refused to a visitor, an account under 18 and an out-of-date version;
-- - policy historical_document_acceptances_select_own: the member reads their own row (allowed)
--   and nobody else's (denied);
-- - a historical document can't drop below Adult, and its per-work line keeps its shape;
-- - the story page, the reader and the link card carry it (plain cover, no quote).
begin;

create extension if not exists pgtap with schema extensions;

select plan(22);

create function pg_temp.sign_out(headers text) returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true),
         set_config('request.headers', headers, true);
$$;
create function pg_temp.sign_in_as(user_id uuid) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.headers', '{}', true),
         set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Setup: adult_writer's "Stația meteo" is Adult, with one chapter, a historical document ---------- */

-- S1-E10-15: a visitor reads an Adult work only when it is a public-domain classic, so it is one.
insert into public.classic_authors (id, name, died_year)
values ('54600000-0000-4000-8000-000000000001', 'Maria Test', 1900);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'histdoc1', 1,
  'Unu', 'x', 20, 'published', 'Unu', repeat('cuvânt ', 20), 20, now() - interval '1 day');
update public.stories set rating = '18_plus',
  classic_author_id = '54600000-0000-4000-8000-000000000001', context_note = 'extremist_historical',
  context_note_views = '{"en": "It argues for revolutionary terror.", "ro": "Susține teroarea revoluționară."}',
  first_published_at = now() - interval '1 day', last_chapter_published_at = now() - interval '1 day'
where id = '00000000-0000-4000-9000-000000000001';

/* ---------- 1. A visitor accepts on each visit, and nothing is stored ---------- */

select pg_temp.sign_out('{}');
select is(public.get_story_page('statia-meteo-seed01') #>> '{historical_document,kind}', 'extremist_historical',
  'the story page says the work is a historical document');
select is(public.get_story_page('statia-meteo-seed01') #>> '{historical_document,views,ro}',
  'Susține teroarea revoluționară.', 'with the staff-written line per interface language');
select is(public.get_story_page('statia-meteo-seed01') ->> 'mature_gate', 'answer',
  'and asks a visitor to accept first (B25)');
select pg_temp.sign_out('{"x-visitor-adult": "yes", "x-visitor-mature": "yes"}');
select is(public.get_chapter('statia-meteo-seed01', 'histdoc1') ->> 'body', '',
  'the mature answer never stands in for the historical acceptance');
select pg_temp.sign_out('{"x-visitor-adult": "yes", "x-visitor-historical": "yes"}');
select isnt(public.get_chapter('statia-meteo-seed01', 'histdoc1') ->> 'body', '',
  'once the visitor accepted for this visit, the text arrives');
select is(public.get_chapter('statia-meteo-seed01', 'histdoc1') #>> '{story,historical_document,kind}',
  'extremist_historical', 'and the reader knows to show the context note and the side note');
select pg_temp.sign_out('{}');
select throws_ok($$ select public.confirm_historical_document('2026-12-18', 'en', 'I accept.') $$,
  '42501', null, 'a visitor can''t accept for an account');

/* ---------- 2. A signed-in adult accepts once per account per text version ---------- */

select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000007');
select is(public.get_chapter('statia-meteo-seed01', 'histdoc1') ->> 'mature_gate', 'answer',
  'an adult reader is asked first');
select is(public.get_chapter('statia-meteo-seed01', 'histdoc1') ->> 'body', '', 'and gets no text yet');
select throws_ok($$ select public.confirm_historical_document('2001-01-01', 'en', 'I accept.') $$,
  '22023', null, 'an out-of-date wording can''t be accepted');
select lives_ok($$ select public.confirm_historical_document(
    public.get_story_page('statia-meteo-seed01') #>> '{historical_document,text_version}', 'en',
    'Reading it is your own choice. I understand and accept, open it') $$,
  'the adult accepts the wording in force');
select lives_ok($$ select public.confirm_historical_document(
    public.get_story_page('statia-meteo-seed01') #>> '{historical_document,text_version}', 'en',
    'Reading it is your own choice. I understand and accept, open it') $$,
  'a second click is harmless');
select is(public.get_chapter('statia-meteo-seed01', 'histdoc1') ->> 'body', repeat('cuvânt ', 20),
  'then reads the whole chapter');
select is((select count(*)::integer from public.historical_document_acceptances), 1,
  'allowed: historical_document_acceptances_select_own: the member reads their one acceptance');
select hasnt_column('public', 'historical_document_acceptances', 'story_id',
  'the acceptance names no work (GDPR art. 9)');
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000015');
select is((select count(*)::integer from public.historical_document_acceptances), 0,
  'denied: historical_document_acceptances_select_own: another member reads nobody else''s acceptance');
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.confirm_historical_document('2026-12-18', 'en', 'I accept.') $$,
  '42501', null, 'an account under 18 can''t accept');

/* ---------- 3. A new text version asks again ---------- */

reset role;
update public.settings set value = '"2027-01-01"'::jsonb where key = 'historical_document_text_version';
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000007');
select is(public.get_story_page('statia-meteo-seed01') ->> 'mature_gate', 'answer',
  'when the wording changes, the member is asked again');

/* ---------- 4. The rules on the story and the link card ---------- */

reset role;
select throws_ok($$ update public.stories set rating = '16_plus'
    where id = '00000000-0000-4000-9000-000000000001' $$,
  '23514', null, 'a historical document can''t drop below Adult');
select throws_ok($$ update public.stories set context_note_views = '{"en": ""}'
    where id = '00000000-0000-4000-9000-000000000001' $$,
  '23514', null, 'an empty per-work line is refused');
select is(public.link_card_story_details('00000000-0000-4000-9000-000000000001') #>> '{cover,plain}', 'true',
  'its link card draws the plain cover');
select is(public.link_card_story_details('00000000-0000-4000-9000-000000000001') ->> 'historical_document', 'true',
  'and says it is a historical document');

select * from finish();
rollback;
