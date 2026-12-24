-- Database tests for names of tags, genres and moods in every interface language (S1-E18-16).
-- What it proves:
-- - staff see what a language lacks and save a list of names in one go; support and members can't;
-- - each refused name says why: unknown, empty, too long, fixed or taken, and by which tag; a
--   rejected tag gets no name; the good names of the same list are saved;
-- - a language opens only when no approved tag, genre or mood lacks a name in it, and the refusal
--   carries the number; a waiting tag doesn't hold it back, but can't be approved without its name;
-- - Discover's lists and the story page carry the new names beside the old two;
-- - a tag on more than 100 stories leaves them to the job, which finishes them; a tag on few
--   stories refreshes search at once; only staff read the waiting list (allowed and denied).
begin;

create extension if not exists pgtap with schema extensions;

select plan(34);

-- This test is about closed languages. The site's own ones opened with S1-E18-22, so they are closed
-- again here, inside the test's transaction.
update public.languages set status = 'closed' where is_interface and code not in ('en', 'ro');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- "names_missing 230": the hint and the detail of an error, or null when nothing went wrong.
create function pg_temp.refusal_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
  raised_detail text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint, raised_detail = pg_exception_detail;
  return raised_hint || ' ' || raised_detail;
end;
$$;
create function pg_temp.problem_of(answer jsonb) returns text language sql as $$
  select answer #>> '{refused,0,problem}';
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- One tag that waits and one that staff rejected.
insert into public.tags (name, normalised_name, status) values
  ('Ploaie epic622', public.normalise_tag('Ploaie epic622'), 'waiting'),
  ('Reclama epic622', public.normalise_tag('Reclama epic622'), 'rejected');
create temporary table tag_ids on commit drop as select name, id::text as id from public.tags;
grant select on tag_ids to authenticated;

-- S1-E18-04: it also opens only with help numbers where it is read and checked report texts.
update public.languages set reader_countries = '{RO}', are_report_texts_checked = true where code = 'sv';

-- Swedish plays a language without names, and only English and Romanian have some, so the real names
-- of the later languages (S1-E18-05 to S1-E18-12) go away for this test.
update public.genres set names = names - array['sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];
update public.moods set names = names - array['sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];
delete from public.tag_names where language_code not in ('en', 'ro');

/* ---------- Who may write names ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select * from public.admin_names_to_write('sv') $$, '42501', null,
  'a member can''t list what a language lacks');
select throws_ok($$ select public.admin_save_names('sv', '[{"kind": "mood", "key": "sad", "name": "Sorglig"}]') $$,
  '42501', null, 'a member can''t save names');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select throws_ok($$ select public.admin_save_names('sv', '[{"kind": "mood", "key": "sad", "name": "Sorglig"}]') $$,
  '42501', null, 'nor can support');
select throws_ok($$ select public.save_one_name('sv', 'mood', 'sad', 'Sorglig') $$, '42501', null,
  'nobody calls the inner step');

/* ---------- What a language lacks ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is((select count(*) from public.admin_names_to_write('sv') where kind = 'mood'), 12::bigint,
  'a moderator sees the twelve moods without a Swedish name');
select is((select is_waiting from public.admin_names_to_write('sv')
           where key = (select id from tag_ids where name = 'Ploaie epic622')), true,
  'a waiting tag is on the list, marked');
select is((select count(*) from public.admin_names_to_write('sv')
           where key = (select id from tag_ids where name = 'Reclama epic622')), 0::bigint,
  'a rejected tag is not');
select is((select count(*) from public.admin_names_to_write('ro') where kind <> 'tag'), 0::bigint,
  'no genre or mood lacks its Romanian name');
select throws_ok($$ select * from public.admin_names_to_write('hu') $$, '22023', null,
  'Hungarian is no interface language');

/* ---------- Saving a list ---------- */

select is(public.admin_save_names('sv', '[
    {"kind": "mood", "key": "sad", "name": "  Sorglig "},
    {"kind": "genre", "key": "romance", "name": "Romantik"},
    {"kind": "tag", "key": "love", "name": "Kärlek"}]') -> 'saved', '3'::jsonb,
  'a mood, a genre and a tag by its English name get their Swedish names');
select is((select names ->> 'sv' from public.moods where slug = 'sad'), 'Sorglig', 'without the spaces around it');
select is(public.admin_save_names('sv', '[{"kind": "tag", "key": "love", "name": "Kärleken"}]') -> 'saved', '1'::jsonb,
  'a name can be corrected');
select is(public.admin_save_names('sv', '[{"kind": "tag", "key": "family", "name": "kärleken"},
    {"kind": "mood", "key": "funny", "name": "Rolig"}]'),
  '{"saved": 1, "refused": [{"kind": "tag", "key": "family", "name": "kärleken", "problem": "taken", "taken_by": "Love"}]}'::jsonb,
  'a name another tag has is refused and says whose it is; the good one is saved');
select is(pg_temp.problem_of(public.admin_save_names('sv', '[{"kind": "genre", "key": "nothing", "name": "Inget"}]')),
  'unknown', 'an unknown genre is refused');
select is(pg_temp.problem_of(public.admin_save_names('sv', '[{"kind": "tag", "key": "Reclama epic622", "name": "Reklam"}]')),
  'unknown', 'a rejected tag gets no name');
select is(pg_temp.problem_of(public.admin_save_names('sv', '[{"kind": "mood", "key": "tense", "name": " "}]')),
  'empty', 'an empty name is refused');
select is(pg_temp.problem_of(public.admin_save_names('sv',
    jsonb_build_array(jsonb_build_object('kind', 'mood', 'key', 'tense', 'name', repeat('a', 41))))),
  'too_long', 'a name over 40 characters is refused');
select is(pg_temp.problem_of(public.admin_save_names('ro', '[{"kind": "mood", "key": "sad", "name": "Mâhnit"}]')),
  'fixed', 'the Romanian name of a mood stays in its own column');
select throws_ok($$ select public.admin_save_names('sv', '[]') $$, '22023', null, 'an empty list is refused');
reset role;
select ok(exists (select 1 from public.audit_log where action = 'tag.names_loaded'
    and target_id = 'sv' and after_values = '{"saved": 3, "refused": 0}'),
  'the audit log keeps how many names were saved');
select throws_ok($$ update public.moods set names = '{"hu": "Szomorú"}' where slug = 'sad' $$, '23514', null,
  'the column takes interface languages only');

/* ---------- Opening a language ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_set_staff_languages('00000000-0000-4000-8000-000000000010', '{ro,en,sv}');
select is(pg_temp.refusal_of($$ select public.admin_set_language_status('sv', 'open') $$),
  'names_missing ' || (select count(*) from public.admin_names_to_write('sv') where not is_waiting),
  'Swedish can''t open while names are missing, and the answer says how many');
select ok((public.admin_save_names('sv', (select jsonb_agg(jsonb_build_object('kind', kind, 'key', key,
    'name', 'sv ' || left(key, 36))) from public.admin_names_to_write('sv') where not is_waiting)) ->> 'saved')::int > 200,
  'staff load the rest in one list');
select is(public.admin_set_language_status('sv', 'open'), 'open'::public.language_status,
  'then Swedish opens, although a waiting tag has no Swedish name');
select is(pg_temp.refusal_of(format($$ select public.admin_name_tag(%L, '{"ro": "Ploaie epic622", "en": "Rain epic622"}') $$,
    (select id from tag_ids where name = 'Ploaie epic622'))) like '%sv:empty%', true,
  'that tag can''t be approved until it has one');

/* ---------- What readers get ---------- */

reset role;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'names622', 1,
  'Unu', 'x', 3, 'published', 'Unu', 'Primul capitol aici.', 3, now());
update public.stories set mood_slugs = array['sad'], genre_slugs = array['romance']
where id = '00000000-0000-4000-9000-000000000001';
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select is((select names from public.story_list_moods() where slug = 'sad'),
  '{"en": "Sad", "ro": "Trist", "sv": "Sorglig"}'::jsonb, 'Discover''s mood filter carries every name');
select is((select names ->> 'sv' from public.story_list_genres() where slug = 'romance'), 'Romantik',
  'and so does the genre filter');
select is(public.get_story_page('statia-meteo-seed01') #> '{moods,0}',
  '{"slug": "sad", "name_en": "Sad", "name_ro": "Trist", "names": {"en": "Sad", "ro": "Trist", "sv": "Sorglig"}}'::jsonb,
  'the story page keeps the two old names and adds the names by language');

/* ---------- Search words of a tag on many stories ---------- */

reset role;
insert into public.stories (user_id, title, slug, language_code, category_id, rating)
select '00000000-0000-4000-8000-000000000001', 'Many ' || counter, 'many-epic622-' || counter, 'en',
  (select id from public.categories where slug = 'fiction'), 'all_ages'
from generate_series(1, 101) as counter;
insert into public.story_tags (story_id, tag_id, user_id)
select stories.id, (select tags.id from public.tags where tags.name = 'Fantasy'), stories.user_id
from public.stories where slug like 'many-epic622-%';
delete from public.story_search_waiting;

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select public.admin_save_names('sv', '[{"kind": "tag", "key": "fantasy", "name": "Fantasi epic622"}]');
select is((select count(*) >= 101 from public.story_search_waiting), true,
  'allowed: story_search_waiting_select_staff (staff see that the stories of a much-used tag wait)');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*) from public.story_search_waiting), 0::bigint,
  'denied: story_search_waiting_select_staff (a member sees none of them)');
select throws_ok($$ select public.refresh_waiting_story_search(1) $$, '42501', null, 'nor can a member run the job');
reset role;
select is(public.refresh_waiting_story_search(1), 1, 'the job takes as many as it is told');
select ok(public.refresh_waiting_story_search(1000) >= 100, 'then the rest');
select is((select count(*) from public.story_search_waiting), 0::bigint, 'and nothing waits');

select * from finish();
rollback;
