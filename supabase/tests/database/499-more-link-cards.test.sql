-- Database tests for the link preview cards of chapters, public spaces, threads, private spaces and
-- classes (NEWLOOK-13b part 2; boards P02, P04, P07; Robert, 11 Dec 2026, 07:01 UTC: "Supabase, on
-- each change").
-- What it proves:
-- - publishing a chapter gives it a card, due for drawing; a draft gets none;
-- - the chapter card's details: its story and writer, its place ("Chapter 2", "of N" only once a
--   last chapter is marked), its title and reading time, and never its text or the user ID;
-- - a chapter's shared link carries the chapter's card, and the story's card until it is drawn;
-- - a fully public space and its threads have cards; a space for under-16s has none of its own;
-- - space_search_head() gives a public space's page its card, a thread its own card, and any
--   other space the card that names nothing (P07), never its name; a thread's page also gets
--   the thread's title for its og:description, not the space's description (Version 97);
-- - renaming a space makes its card and its threads' cards due again;
-- - a thread moderators hid loses its card's details.
begin;

create extension if not exists pgtap with schema extensions;

select plan(20);

-- Security definer: the test reads cards while acting as service_role, which may only call the
-- link card functions, not read the table (as in production).
create function pg_temp.card_id(kind text, subject uuid) returns uuid language sql security definer as $$
  select id from public.link_cards where subject_kind = kind and subject_id = subject;
$$;
-- Gives a card a drawn file, as link_card_worker_save() would, so the head functions point at it.
create function pg_temp.draw(kind text, subject uuid, file_name text) returns void language sql as $$
  update public.link_cards set file_path = file_name, alt_text = 'Alt ' || kind, stale = false
  where subject_kind = kind and subject_id = subject;
$$;

/* ---------- 1. Chapters ---------- */

-- adult_writer's All ages "Stația meteo" (slug statia-meteo-seed01), published to everyone.
update public.stories set first_published_at = now(), visibility = 'public', rating = 'all_ages',
  class_only = false
where id = '00000000-0000-4000-9000-000000000001';
update public.chapters set deleted_at = now() where story_id = '00000000-0000-4000-9000-000000000001';
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values
  ('c4990000-0000-4000-8000-000000000001', '00000000-0000-4000-9000-000000000001',
   '00000000-0000-4000-8000-000000000001', 'card4991', 1, 'Unu', 'x', 3, 'published', 'Unu',
   'Un capitol scurt.', 120, now()),
  ('c4990000-0000-4000-8000-000000000002', '00000000-0000-4000-9000-000000000001',
   '00000000-0000-4000-8000-000000000001', 'card4992', 2, 'Doi', 'x', 3, 'published', 'Doi',
   'Al doilea capitol.', 450, now()),
  ('c4990000-0000-4000-8000-000000000003', '00000000-0000-4000-9000-000000000001',
   '00000000-0000-4000-8000-000000000001', 'card4993', 3, 'Trei', 'x', 3, 'draft', null, null, null, null);

select ok((select stale from public.link_cards
           where id = pg_temp.card_id('chapter', 'c4990000-0000-4000-8000-000000000002')),
  'publishing a chapter gives it a card, due for drawing');
select is(pg_temp.card_id('chapter', 'c4990000-0000-4000-8000-000000000003'), null,
  'a draft chapter gets no card');

select is(public.link_card_details('chapter', 'c4990000-0000-4000-8000-000000000002') ->> 'story_title',
  'Stația meteo', 'the chapter card names its story');
select is(public.link_card_details('chapter', 'c4990000-0000-4000-8000-000000000002') ->> 'kind_number', '2',
  'and its place among the chapters');
select is(public.link_card_details('chapter', 'c4990000-0000-4000-8000-000000000002') ->> 'last_kind_number', null,
  'with no "of N" while no last chapter is marked (CALM-6)');
select is(public.link_card_details('chapter', 'c4990000-0000-4000-8000-000000000002') ->> 'minutes', '3',
  'and its reading time at 200 words a minute');
select ok(not (public.link_card_details('chapter', 'c4990000-0000-4000-8000-000000000002')
               ?| array['published_body', 'body', 'user_id']),
  'and never the chapter''s text or the user ID (P07)');
select is(public.link_card_details('chapter', 'c4990000-0000-4000-8000-000000000003'), null,
  'a draft chapter has no details to draw');

insert into public.link_cards (subject_kind, subject_id)
values ('story', '00000000-0000-4000-9000-000000000001')
on conflict on constraint link_cards_one_per_subject do nothing;
select pg_temp.draw('story', '00000000-0000-4000-9000-000000000001', 'aaaaaaaa-4990-4000-8000-000000000001.png');
select is(public.get_link_preview('statia-meteo-seed01', 'card4992') #>> '{card,path}',
  'aaaaaaaa-4990-4000-8000-000000000001.png',
  'a chapter''s shared link carries the story''s card until the chapter''s is drawn');
select pg_temp.draw('chapter', 'c4990000-0000-4000-8000-000000000002', 'aaaaaaaa-4990-4000-8000-000000000002.png');
select is(public.get_link_preview('statia-meteo-seed01', 'card4992') #>> '{card,path}',
  'aaaaaaaa-4990-4000-8000-000000000002.png', 'and then the chapter''s own card');

/* ---------- 2. Spaces and threads ---------- */

-- fantasy-writers-circle is open and for 16 and over (fully public); young-poets is for under-16s.
-- refuse_space_writer() checks who is posting, so the thread is written as adult_writer, who may
-- post in an open space.
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
insert into public.forum_threads (id, user_id, forum_id, title)
values ('f4990000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-a000-000000000a11', 'Ce sistem de magie folosiți?');
select set_config('request.jwt.claims', '', true);
create temporary table thread_number as
select forum_threads.thread_number as value from public.forum_threads where id = 'f4990000-0000-4000-8000-000000000001';
grant select on thread_number to anon;

select ok(pg_temp.card_id('thread', 'f4990000-0000-4000-8000-000000000001') is not null,
  'a new thread in a fully public space gets a card');
select is(pg_temp.card_id('space', '00000000-0000-4000-a000-000000000a02'), null,
  'a space for under-16s has no card of its own');

insert into public.link_cards (subject_kind, subject_id)
values ('space', '00000000-0000-4000-a000-000000000a01')
on conflict on constraint link_cards_one_per_subject do nothing;
select pg_temp.draw('space', '00000000-0000-4000-a000-000000000a01', 'aaaaaaaa-4990-4000-8000-000000000003.png');
select pg_temp.draw('thread', 'f4990000-0000-4000-8000-000000000001', 'aaaaaaaa-4990-4000-8000-000000000004.png');
insert into public.link_cards (subject_kind, subject_id)
values ('private_space', public.link_card_fixed_subject('ro'))
on conflict on constraint link_cards_one_per_subject do nothing;
select pg_temp.draw('private_space', public.link_card_fixed_subject('ro'), 'aaaaaaaa-4990-4000-8000-000000000005.png');

set local role anon;
select is(public.space_search_head('fantasy-writers-circle') #>> '{card,path}',
  'aaaaaaaa-4990-4000-8000-000000000003.png', 'a visitor gets a public space''s card on its page');
select is(public.space_search_head('fantasy-writers-circle', (select value from thread_number)) #>> '{card,path}',
  'aaaaaaaa-4990-4000-8000-000000000004.png', 'and a thread''s own card on the thread');
select is(public.space_search_head('fantasy-writers-circle', (select value from thread_number)) #>> '{thread,title}',
  'Ce sistem de magie folosiți?',
  'a thread''s page gets its title for og:description (LINKCARDS-FIT, Version 97)');
select is(public.space_search_head('fantasy-writers-circle', (select value from thread_number)) ->> 'description', null,
  'and not the space''s description');
select is(public.space_search_head('young-poets'),
  '{"indexable": false, "card": {"path": "aaaaaaaa-4990-4000-8000-000000000005.png", "alt": "Alt private_space"}, "description": null, "thread": null,
    "cards": {"ro": {"path": "aaaaaaaa-4990-4000-8000-000000000005.png", "alt": "Alt private_space"}}}'::jsonb,
  'a space for under-16s stays out of search and shows the card that names nothing (P07)');
reset role;

update public.link_cards set stale = false;
update public.spaces set name = 'Cercul fanteziei', name_key = public.space_name_key('Cercul fanteziei')
where id = '00000000-0000-4000-a000-000000000a01';
select ok((select stale from public.link_cards where id = pg_temp.card_id('space', '00000000-0000-4000-a000-000000000a01'))
          and (select stale from public.link_cards where id = pg_temp.card_id('thread', 'f4990000-0000-4000-8000-000000000001')),
  'renaming a space makes its card and its threads'' cards due again');

/* ---------- 3. Moderation ---------- */

insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-8000-000000000001', 'forum_thread', 'f4990000-0000-4000-8000-000000000001', 'hidden',
  '00000000-0000-4000-8000-000000000010', 'Card test.');
select is(public.link_card_details('thread', 'f4990000-0000-4000-8000-000000000001'), null,
  'a thread moderators hid has no details to draw');
select ok((select stale from public.link_cards where id = pg_temp.card_id('thread', 'f4990000-0000-4000-8000-000000000001')),
  'and its card is due, so the worker withdraws its file');

select * from finish();
rollback;
