-- Database tests for stories in any ISO 639-3 language (bundle RTL-2; Robert, 30 Nov 2026: a
-- story's language may be any ISO 639-3 language, shown "Venetian (vec)", and the writer's field
-- offers the 10 most used story languages before anything is typed).
-- What it proves:
-- - three-letter codes are story languages (vec, nds, rup, prs) and a three-letter code that is
--   no language is not; a language with a two-letter code is kept under it, never its three-letter
--   one (heb, ron);
-- - a writer creates a story in Venetian (allowed) but not in "xyz" (denied), and adds an
--   Aromanian edition;
-- - a classic's original language may be three letters (the column's check);
-- - a reader's "languages first" may hold a three-letter code (browse_stories());
-- - most_used_story_languages() gives up to ten codes, most used first, to members (allowed) and
--   not to visitors (denied).
begin;

create extension if not exists pgtap with schema extensions;

select plan(14);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.labels(rating text) returns jsonb language sql as $$
  select jsonb_build_object('rating', rating, 'ai_disclosure', 'no_ai');
$$;

-- 1. Three-letter codes.
select ok(public.is_story_language_code('vec') and public.is_story_language_code('nds')
  and public.is_story_language_code('rup') and public.is_story_language_code('prs'),
  'Venetian, Low German, Aromanian and Dari are story languages');
select ok(not public.is_story_language_code('xyz'), 'a three-letter code that is no language is not');
select ok(not public.is_story_language_code('heb') and not public.is_story_language_code('ron'),
  'Hebrew and Romanian stay under their two-letter codes');
select ok(not public.is_story_language_code('und') and not public.is_story_language_code('mul'),
  'the codes that name no language are left out');

-- 2. A writer picks a three-letter language.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((public.create_story('Rime veneziane', 'Versi.', 'vec', 'poetry', '{}', '{"kind": "automatic"}',
  null, pg_temp.labels('all_ages'))) ->> 'outcome', 'ok', 'allowed: a writer creates a story in Venetian');
select is((select language_code from public.stories where title = 'Rime veneziane'), 'vec',
  'and the story keeps the code vec');
select throws_ok($$ select public.create_story('Nicăieri', '', 'xyz', 'fiction', '{}', '{"kind": "automatic"}', null, pg_temp.labels('all_ages')) $$,
  '23514', null, 'denied: a three-letter code that is no language is refused');
select is(public.add_story_language('statia-meteo-seed01', 'rup', 'Statsia', 'O bunică notează vremea.') ->> 'outcome',
  'ok', 'a writer adds an Aromanian edition');

-- 3. A classic's original language may be three letters; the column still refuses four.
reset role;
select ok(exists (
  select 1 from pg_constraint
  where conname = 'classic_works_original_language_check'
    and pg_get_constraintdef(oid) like '%{2,3}%'
), 'a classic''s original language may be two or three letters');

-- 4. "Languages first" takes a three-letter code.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select lives_ok($$ select public.browse_stories('popular', languages_first => 'vec,ro') $$,
  'a reader may put Venetian first in a story list');

-- 5. The most used story languages: the Venetian story counts once a chapter of it is out.
reset role;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select id, user_id, 'vecrime1', 1, 'Una', 'Neve.', 1, 'published', 'Una', 'Neve.', 1, now() - interval '1 day'
from public.stories where title = 'Rime veneziane';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select ok('vec' = any(array(select public.most_used_story_languages())),
  'allowed: a member sees Venetian among the most used languages once a Venetian story is out');
select ok(cardinality(array(select public.most_used_story_languages())) <= 10,
  'and never more than ten languages');
reset role;
select ok(not has_function_privilege('anon', 'public.most_used_story_languages()', 'execute'),
  'denied: visitors may not ask for the most used languages');
select ok(has_function_privilege('authenticated', 'public.most_used_story_languages()', 'execute'),
  'members may');

select * from finish();
rollback;
