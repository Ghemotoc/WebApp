-- Database test: tags that are translations of each other become one tag (S1-E18-39).
-- What it proves: after a join a story shows the tag that stayed, once; an old name or address leads
-- to it; followers and picked topics move, once each; page looks, badges and sponsor choices move;
-- no story looks changed; the join is written down for staff only; nobody can join tags by hand.
-- Personas: adult_writer (…01), teen_17 (…02) and kid_14_ok (…03) follow tags; moderator (…10) reads
-- the record; support (…11) and visitors can't. Test data: two made-up tag pairs and the three seeded
-- stories, inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(31);

create or replace function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Test data: "test frost" stays, "test îngheț" goes ---------- */

insert into public.tags (id, name, normalised_name, status, genre_slug, is_recommended) values
  ('00000000-0000-4000-8000-000000710001', 'Test frost', public.normalise_tag('Test frost'), 'approved', null, false),
  ('00000000-0000-4000-8000-000000710002', 'test îngheț', public.normalise_tag('test îngheț'), 'approved', 'fantasy', true),
  ('00000000-0000-4000-8000-000000710003', 'Test chill', public.normalise_tag('Test chill'), 'approved', null, false);
insert into public.tag_names (tag_id, language_code, name, normalised_name) values
  ('00000000-0000-4000-8000-000000710001', 'en', 'Test frost', public.normalise_tag('Test frost')),
  ('00000000-0000-4000-8000-000000710002', 'en', 'Test freeze', public.normalise_tag('Test freeze')),
  ('00000000-0000-4000-8000-000000710002', 'ro', 'Test îngheț', public.normalise_tag('Test îngheț'));

create temporary table three_stories on commit drop as
  select stories.id, stories.slug, stories.user_id, row_number() over (order by stories.slug) as place
  from public.stories where stories.slug like '%-seed0_';
grant select on three_stories to authenticated, anon;
delete from public.story_tags where story_id in (select id from three_stories);
-- Story 1 has the old tag, story 2 has both and story 3 has the one that stays.
insert into public.story_tags (story_id, tag_id, user_id, created_at)
select id, '00000000-0000-4000-8000-000000710002', user_id, timestamptz '2026-11-01 10:00+00' from three_stories where place in (1, 2);
insert into public.story_tags (story_id, tag_id, user_id)
select id, '00000000-0000-4000-8000-000000710001', user_id from three_stories where place in (2, 3);
update public.stories set rank_badge_tag_ids = array['00000000-0000-4000-8000-000000710002', '00000000-0000-4000-8000-000000710001']::uuid[]
where id = (select id from three_stories where place = 2);

-- Person 1 follows the old tag, person 2 both. Person 1 picked the old one, person 3 both.
insert into public.topic_follows (user_id, tag_id) values
  ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000710002'),
  ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000710002'),
  ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000710001');
insert into public.reading_preferences (user_id, preference_kind, tag_id) values
  ('00000000-0000-4000-8000-000000000001', 'topic', '00000000-0000-4000-8000-000000710002'),
  ('00000000-0000-4000-8000-000000000003', 'topic', '00000000-0000-4000-8000-000000710002'),
  ('00000000-0000-4000-8000-000000000003', 'topic', '00000000-0000-4000-8000-000000710001');
insert into public.list_page_backgrounds (tag_id, palette, user_id) values
  ('00000000-0000-4000-8000-000000710002', 'sky', '00000000-0000-4000-8000-000000000009');

create temporary table stories_before on commit drop as
  select id, title, slug, first_published_at, last_chapter_published_at from public.stories;
create temporary table chapters_before on commit drop as
  select id, updated_at from public.chapters;

/* ---------- 1. The join ---------- */

select is(public.join_tags('00000000-0000-4000-8000-000000710001', '00000000-0000-4000-8000-000000710002'), 2,
  'joining tells how many stories had the old tag');
select is((select count(*)::integer from public.tags where id = '00000000-0000-4000-8000-000000710002'), 0,
  'the old tag is gone');
select results_eq(
  $$ select place, (select count(*)::integer from public.story_tags where story_id = three_stories.id),
       (select count(*)::integer from public.story_tags where story_id = three_stories.id
          and tag_id = '00000000-0000-4000-8000-000000710001')
     from three_stories order by place $$,
  $$ values (1::bigint, 1, 1), (2::bigint, 1, 1), (3::bigint, 1, 1) $$,
  'each story has the joined tag once, the one that had both included');
select is((select created_at from public.story_tags where story_id = (select id from three_stories where place = 1)),
  timestamptz '2026-11-01 10:00+00', 'the joined tag takes the old one''s place on the story');
select is((select rank_badge_tag_ids from public.stories where id = (select id from three_stories where place = 2)),
  array['00000000-0000-4000-8000-000000710001']::uuid[], 'a badge the writer picked stays, once');
select is((select genre_slug || ' ' || is_recommended from public.tags where id = '00000000-0000-4000-8000-000000710001'),
  'fantasy true', 'the genre and the recommendation that only the old tag had move along');
select is((select count(*)::integer from public.story_search_waiting where story_id in (select id from three_stories)), 3,
  'search writes the words of these stories again');

/* ---------- 2. Members and staff choices ---------- */

select results_eq(
  $$ select user_id::text, count(*)::integer from public.topic_follows
     where tag_id = '00000000-0000-4000-8000-000000710001' group by user_id order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001', 1), ('00000000-0000-4000-8000-000000000002', 1) $$,
  'who followed the old tag follows the joined one, once');
select results_eq(
  $$ select user_id::text, count(*)::integer from public.reading_preferences
     where tag_id = '00000000-0000-4000-8000-000000710001' group by user_id order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001', 1), ('00000000-0000-4000-8000-000000000003', 1) $$,
  'who picked the old tag has the joined one, once');
select is((select palette from public.list_page_backgrounds where tag_id = '00000000-0000-4000-8000-000000710001'), 'sky',
  'the background of the old page moves to the joined page');

/* ---------- 3. Old names and addresses ---------- */

select is(public.tag_for_name('Test îngheț'), '00000000-0000-4000-8000-000000710001'::uuid,
  'a writer who types the old word gets the joined tag');
select is(public.tag_for_name('TEST INGHET'), '00000000-0000-4000-8000-000000710001'::uuid,
  'in capitals and without accents too');
select is(public.tag_for_name('test freeze'), '00000000-0000-4000-8000-000000710001'::uuid,
  'and so does the old tag''s name in another language');
select is(public.joined_tag_id('no such tag'), null, 'a word that was never a tag finds nothing');
select is(public.story_list_search_head('tag', 'test îngheț') ->> 'key', 'Test frost',
  'the old address finds the joined tag under its own name, so the server forwards it');
select is((select tag_id from public.topic_ids_of('tag', 'test îngheț')), '00000000-0000-4000-8000-000000710001'::uuid,
  'and following from the old address follows the joined tag');
select is(
  (select count(*) from public.listed_stories('tag', 'test îngheț', null, null, null)),
  (select count(*) from public.listed_stories('tag', 'Test frost', null, null, null)),
  'the old address lists the same stories');
create temporary table tag_count on commit drop as select count(*)::integer as how_many from public.tags;
select lives_ok(
  $$ select public.set_story_tags((select id from three_stories where place = 3),
       (select user_id from three_stories where place = 3), array['test îngheț', 'Test frost']) $$,
  'a writer saves both words');
select is(
  (select array_agg(tag_id) from public.story_tags where story_id = (select id from three_stories where place = 3)),
  array['00000000-0000-4000-8000-000000710001']::uuid[], 'and the story gets one tag');
select is((select count(*)::integer from public.tags), (select how_many from tag_count), 'no new tag is made');

/* ---------- 4. Stories stay as they are ---------- */

select results_eq(
  'select id, title, slug, first_published_at, last_chapter_published_at from public.stories order by id',
  'select id, title, slug, first_published_at, last_chapter_published_at from stories_before order by id',
  'no title, address or date of a story changes');
select results_eq('select id, updated_at from public.chapters order by id', 'select id, updated_at from chapters_before order by id',
  'and no chapter');

/* ---------- 5. Joins that follow each other, and joins that can't be ---------- */

select lives_ok(
  $$ select public.join_tags('00000000-0000-4000-8000-000000710003', '00000000-0000-4000-8000-000000710001') $$,
  'the joined tag can be joined into a third one');
select is(public.joined_tag_id('test îngheț'), '00000000-0000-4000-8000-000000710003'::uuid,
  'and the first old name leads to the third tag');
select throws_ok(
  $$ select public.join_tags('00000000-0000-4000-8000-000000710003', '00000000-0000-4000-8000-000000710003') $$,
  '23514', null, 'a tag can''t be joined with itself');
select throws_ok(
  $$ select public.join_tags('00000000-0000-4000-8000-000000710003', '00000000-0000-4000-8000-000000710002') $$,
  'P0002', null, 'a tag that is gone can''t be joined again');

/* ---------- 6. Who may read and do what ---------- */

select results_eq(
  $$ select had_both from public.joined_tag_stories
     join public.joined_tags on joined_tags.id = joined_tag_stories.joined_tag_id
     join three_stories on three_stories.id = joined_tag_stories.story_id
     where joined_tags.name = 'test îngheț' order by three_stories.place $$,
  $$ values (false), (true) $$,
  'the record says which stories had the old tag and which had both');
select ok(
  not has_function_privilege('authenticated', 'public.join_tags(uuid, uuid)', 'execute')
  and not has_function_privilege('anon', 'public.join_tags(uuid, uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public.move_tag_links(uuid, uuid, text)', 'execute')
  and not has_function_privilege('authenticated', 'public.joined_tag_id(text)', 'execute')
  and not has_table_privilege('anon', 'public.joined_tags', 'select')
  and not has_table_privilege('authenticated', 'public.joined_tags', 'insert, update, delete')
  and not has_table_privilege('authenticated', 'public.joined_tag_stories', 'insert, update, delete'),
  'nobody signed in can join tags or change the record');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select ok((select count(*) from public.joined_tags) >= 2 and (select count(*) from public.joined_tag_stories) >= 2,
  'allowed: joined_tags_select_staff and allowed: joined_tag_stories_select_staff, a moderator reads both records');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.joined_tags), 0, 'denied: joined_tags_select_staff, a member doesn''t see which tags were joined');
select is((select count(*)::integer from public.joined_tag_stories), 0, 'denied: joined_tag_stories_select_staff, nor on which stories the old tag was');
reset role;

select * from finish();
rollback;
