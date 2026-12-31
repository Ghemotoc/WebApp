-- Database tests for the quick Language filter (story S1-E5-18; the live fault of 23 Dec 2026).
-- The migration writes the filter's rule in a quicker way, so these tests hold it to the old one:
-- - story_languages_written_in() and most_used_story_languages() give the same answer as the rule
--   they replace, for a visitor, an adult, a 14-year-old, a blocked reader and the writer;
-- - a language used only in stories the reader may not see (rated 18+, by a blocked writer, removed
--   by moderators, private) is not offered; the writer of a private story still sees its language;
-- - each language of a story in several languages counts, whichever edition the list shows, and
--   one whose only chapter is a draft, or that moderators removed, doesn't;
-- - nobody can call the internal function from the app.
-- 418 and 448 keep the older cases.
begin;

create extension if not exists pgtap with schema extensions;

select plan(18);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', persona_id, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true);
$$;
-- Whether the caller's language filter offers this language.
create function pg_temp.offered(code text) returns boolean language sql as $$
  select code in (select public.story_languages_written_in());
$$;
-- The rule as it was written before S1-E5-18: how many stories each language has for the caller.
create function pg_temp.old_rule() returns table (language_code text, story_count bigint)
language sql as $$
  select editions.language_code, count(distinct editions.id)
  from public.listed_stories('popular', null, null, null, null) as shown
  join public.stories as editions
    on coalesce(editions.edition_of_story_id, editions.id) = coalesce(shown.edition_of_story_id, shown.id)
  where editions.deleted_at is null
    and public.story_has_readable_chapter(editions.id)
    and not public.is_moderated_away('story', editions.id)
  group by editions.language_code;
$$;
-- Whether both functions agree with it, for whoever is signed in now.
create function pg_temp.agrees_with_old_rule() returns boolean language sql as $$
  select array(select public.story_languages_written_in())
           = array(select language_code from pg_temp.old_rule() order by language_code)
    and array(select public.most_used_story_languages())
           = array(select language_code from pg_temp.old_rule()
                   order by story_count desc, language_code limit 10);
$$;

-- Step 1: adult_writer's stories, each in a language of its own. 01 is Japanese with four other
-- editions: Korean (02), Tamil with only a draft (03), Thai that moderators removed (04), and
-- Swedish (05). 06 is rated 18+, 07 is removed by moderators, 08 is private, 09 is for everyone.
create temporary table made (number integer primary key, language_code text, edition_of integer);
insert into made values (1, 'ja', null), (2, 'ko', 1), (3, 'ta', 1), (4, 'th', 1), (5, 'sv', 1),
  (6, 'hy', null), (7, 'eu', null), (8, 'lt', null), (9, 'ga', null);
create function pg_temp.made_id(number integer) returns uuid language sql immutable as $$
  select ('00000000-0000-4000-9608-00000000000' || number)::uuid;
$$;
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  first_published_at, last_chapter_published_at, visibility, edition_of_story_id)
select pg_temp.made_id(made.number), '00000000-0000-4000-8000-000000000001',
  'language608-' || made.number, 'Language ' || made.number, made.language_code,
  (select id from public.categories where slug = 'fiction'),
  case when made.number = 6 then '18_plus' else 'all_ages' end::public.story_rating, now(), now(),
  case when made.number = 8 then 'private' else 'public' end::public.story_visibility,
  pg_temp.made_id(made.edition_of)
from made order by made.number;
create function pg_temp.made_chapter_id(number integer) returns uuid language sql immutable as $$
  select ('00000000-0000-4000-9609-00000000000' || number)::uuid;
$$;
-- A chapter of another edition translates the first edition's chapter (TRANSLATE-1a).
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body,
  word_count, status, published_title, published_body, published_word_count, first_published_at,
  translation_of_chapter_id)
select pg_temp.made_chapter_id(made.number), pg_temp.made_id(made.number),
  '00000000-0000-4000-8000-000000000001', 'lang608' || made.number, 1, 'Unu', 'x', 1, 'published',
  'Unu', 'Un capitol.', 2, now(), pg_temp.made_chapter_id(made.edition_of)
from made order by made.number;
update public.chapters set status = 'draft', published_body = null, first_published_at = null
where code = 'lang6083';
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
select '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000008', 'story',
  pg_temp.made_id(made.number), 'removed', 'A test'
from made where made.number in (4, 7);

-- Step 2: what a visitor is offered.
select pg_temp.sign_out();
select ok(pg_temp.offered('ga'), 'a story for everyone offers its language');
select ok(pg_temp.offered('ja'), 'a story in several languages offers its first language');
select ok(pg_temp.offered('ko') and pg_temp.offered('sv'), 'and its other languages');
select ok(not pg_temp.offered('ta'), 'but not one whose only chapter is a draft');
select ok(not pg_temp.offered('th'), 'nor one that moderators removed');
select ok(not pg_temp.offered('eu'), 'a story moderators removed offers no language');
select ok(not pg_temp.offered('lt'), 'nor does a private story');
select ok(pg_temp.agrees_with_old_rule(), 'a visitor gets the same answers as before S1-E5-18');

-- Step 3: a reader whose languages make the list show another edition than the first one.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
update public.profiles set reading_languages = array['sv']
where id = '00000000-0000-4000-8000-000000000002';
select ok(pg_temp.offered('ja') and pg_temp.offered('ko') and pg_temp.offered('sv'),
  'a member who reads Swedish still sees every language of that story');
select ok(pg_temp.agrees_with_old_rule(), 'and gets the same answers as before');

-- Step 4: ratings (CLAUDE.md rule 18), blocks (rule 6) and private stories (NEW-1).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select ok(not pg_temp.offered('hy'), 'a 14-year-old isn''t offered the language of an 18+ story');
select ok(pg_temp.agrees_with_old_rule(), 'and gets the same answers as before');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select ok(pg_temp.offered('hy') and pg_temp.offered('lt'),
  'the writer, an adult, is offered the languages of their own 18+ and private stories');
select ok(pg_temp.agrees_with_old_rule(), 'and gets the same answers as before');
insert into public.blocks (user_id, blocked_user_id)
values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select ok(not pg_temp.offered('ga'), 'a reader the writer blocked isn''t offered the writer''s language');
select ok(pg_temp.agrees_with_old_rule(), 'and gets the same answers as before');

-- Step 5: who may call the internal function.
select ok(not has_function_privilege('anon', 'public.readable_language_editions(uuid[])', 'execute'),
  'a visitor can''t call the internal function');
select ok(not has_function_privilege('authenticated', 'public.readable_language_editions(uuid[])', 'execute'),
  'nor can a member');

select * from finish();
rollback;
