-- Database tests for MATURE-1: the frosted mature-content gate (boards B23 and B23b; Robert
-- approved them on 16 Dec 2026, 18:15 to 18:16 UTC).
-- What it proves:
-- - an Adult work staff flagged as mature content sends a visitor no chapter text until they
--   answer the mature question for this visit (X-Visitor-Mature), even after "18 or over";
-- - a signed-in adult answers once for the account (confirm_mature_content()), then reads;
-- - the writer is never asked; a work rated below Adult never asks, flag or not;
-- - confirm_mature_content() refuses a visitor and an account under 18;
-- - where mature_check_countries lists the reader's country, a member without a passed age
--   check is sent to it (B23b) and can't answer the question instead;
-- - staff set the flag through admin_change_story_settings(), versioned with a reason.
begin;

create extension if not exists pgtap with schema extensions;

select plan(17);

create function pg_temp.sign_out(headers text) returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true),
         set_config('request.headers', headers, true);
$$;
create function pg_temp.sign_in_as(user_id uuid) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.headers', '{}', true),
         set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;
-- mature_gate_for() is internal, so the test asks it as the database owner, for the caller set.
create function pg_temp.gate_for(story_id uuid) returns text language sql security definer as $$
  select public.mature_gate_for(stories) from public.stories where stories.id = story_id;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Setup: adult_writer's "Stația meteo" is Adult, with one chapter, flagged mature ---------- */

-- S1-E10-15: a visitor reads an Adult work only when it is a public-domain classic, so it is one.
insert into public.classic_authors (id, name, died_year)
values ('53600000-0000-4000-8000-000000000001', 'Maria Test', 1900);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'mature1a', 1,
  'Unu', 'x', 20, 'published', 'Unu', repeat('cuvânt ', 20), 20, now() - interval '1 day');
update public.stories set rating = '18_plus',
  classic_author_id = '53600000-0000-4000-8000-000000000001', mature_content = true,
  first_published_at = now() - interval '1 day', last_chapter_published_at = now() - interval '1 day'
where id = '00000000-0000-4000-9000-000000000001';

/* ---------- 1. A visitor answers on each visit ---------- */

select pg_temp.sign_out('{}');
select is(public.get_story_page('statia-meteo-seed01') -> 'labels' ->> 'mature_content', 'true',
  'the story page says the work is mature');
select is(public.get_story_page('statia-meteo-seed01') ->> 'mature_gate', 'answer',
  'and asks a visitor the mature question (B23)');
select pg_temp.sign_out('{"x-visitor-adult": "yes"}');
select is(public.get_chapter('statia-meteo-seed01', 'mature1a') ->> 'body', '',
  '"18 or over" alone sends no text of a mature work');
select pg_temp.sign_out('{"x-visitor-adult": "yes", "x-visitor-mature": "yes"}');
select is(public.get_chapter('statia-meteo-seed01', 'mature1a') ->> 'mature_gate', null,
  'once the visitor answered the mature question, nothing is asked');
select isnt(public.get_chapter('statia-meteo-seed01', 'mature1a') ->> 'body', '',
  'and the text arrives');
select pg_temp.sign_out('{}');
select throws_ok($$ select public.confirm_mature_content() $$, '42501', null,
  'a visitor can''t answer for an account');

/* ---------- 2. A signed-in adult answers once for the account ---------- */

select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000001');
select is(public.get_story_page('statia-meteo-seed01') ->> 'mature_gate', null, 'the writer is never asked');
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000007');
select is(public.get_chapter('statia-meteo-seed01', 'mature1a') ->> 'mature_gate', 'answer',
  'an adult reader is asked first');
select is(public.get_chapter('statia-meteo-seed01', 'mature1a') ->> 'body', '', 'and gets no text yet');
select lives_ok($$ select public.confirm_mature_content() $$, 'the adult answers "I''m 18 or over, open it"');
select is(public.get_chapter('statia-meteo-seed01', 'mature1a') ->> 'body', repeat('cuvânt ', 20),
  'then reads the whole chapter');
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.confirm_mature_content() $$, '42501', null,
  'an account under 18 can''t answer it');

/* ---------- 3. B23b: where the age check comes first ---------- */

reset role;
update public.settings set value = '["RO"]'::jsonb where key = 'mature_check_countries';
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000005');
select is(pg_temp.gate_for('00000000-0000-4000-9000-000000000001'), 'age_check',
  'a member without a passed age check is sent to it (B23b)');
select throws_ok($$ select public.confirm_mature_content() $$, '42501', null,
  'and can''t answer the question instead');
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000015');
select is(pg_temp.gate_for('00000000-0000-4000-9000-000000000001'), 'answer',
  'a member whose check passed is asked the question as usual');

/* ---------- 4. Only an Adult work asks, and staff set the flag ---------- */

reset role;
update public.settings set value = '[]'::jsonb where key = 'mature_check_countries';
update public.stories set rating = '16_plus' where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000015');
select is(pg_temp.gate_for('00000000-0000-4000-9000-000000000001'), null,
  'a work rated below Adult never asks, flag or not');
reset role;
update public.stories set rating = '18_plus' where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000010');
select is(public.admin_change_story_settings('00000000-0000-4000-9000-000000000001',
  '{"mature_content": false}', 'other', 'Test') -> 'changed', '["mature_content"]'::jsonb,
  'a moderator takes the flag off with a reason, as a versioned change');

select * from finish();
rollback;
