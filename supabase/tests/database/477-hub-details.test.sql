-- Database tests for the Writers' hub details (NEWLOOK-3c; board A03 of the website new look).
-- What it proves:
-- - admin_set_writer_spotlight_interview(): only contest staff set the interview link, it must be
--   an https address, an empty link takes it off, a pick that isn't there answers false, and each
--   change is in the audit log; admin_writer_spotlights() shows the link;
-- - writers_hub_spotlight() carries the main category, the number of live stories and the link,
--   and a private story doesn't count; writer_live_works() is internal;
-- - my_week_numbers() counts readers' comments left on a paragraph and followers in total, each
--   by the "fewer than 5" rule;
-- - my_story_readers_waiting() counts readers who finished the story's last live chapter, never
--   the writer and never a reader who stopped half way, answers null under 5, answers 0 for
--   someone else's story and refuses a signed-out caller.
-- No new table or policy (one new column on writer_spotlights, already covered by 336).
-- Personas: adult_writer (…01, seed story statia-meteo-seed01), teen_17 (…02), kid_14_ok (…03),
-- teacher (…07), (…08), admin (…09), moderator (…10), blocker (…15). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(23);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or 'ok' when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return 'ok';
exception when others then
  return sqlstate;
end;
$$;
-- A persona's ID from its number.
create function pg_temp.persona(persona_number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-' || lpad(persona_number::text, 12, '0'))::uuid;
$$;
-- Pick IDs the test names later, kept where every role can read them.
create temporary table kept (label text primary key, id uuid) on commit drop;
grant all on kept to anon, authenticated;
create function pg_temp.kept(wanted text) returns uuid language sql as $$
  select id from kept where label = wanted;
$$;
-- How many audit-log rows have an action (the audit log is read only by owners and admins).
create function pg_temp.audit_count(wanted text) returns integer language sql security definer as $$
  select count(*)::integer from public.audit_log where audit_log.action = wanted;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The audit log is append-only, so the test counts from what was there before it.
create temporary table audit_before on commit drop as
  select pg_temp.audit_count('writer_spotlight.interview') as interview;
grant select on audit_before to authenticated;

/* ---------- 1. The interview link on a pick ---------- */

-- An admin (contests area) picks adult_writer for this week; the writer agrees.
select pg_temp.sign_in(pg_temp.persona(9)::text);
insert into kept select 'pick', public.admin_invite_writer_spotlight('adult_writer', public.romania_today(), 'Motiv zq', 'Reason zq');
select pg_temp.sign_in(pg_temp.persona(1)::text);
select public.answer_writer_spotlight(pg_temp.kept('pick'), true);

select is(pg_temp.refusal($$ select public.admin_set_writer_spotlight_interview(pg_temp.kept('pick'), 'https://example.org/a') $$),
  '42501', 'a member can''t set the interview link');
select pg_temp.sign_in(pg_temp.persona(10)::text);
select is(pg_temp.refusal($$ select public.admin_set_writer_spotlight_interview(pg_temp.kept('pick'), 'https://example.org/a') $$),
  '42501', 'a moderator without the contests area can''t either');

select pg_temp.sign_in(pg_temp.persona(9)::text);
select is(public.admin_set_writer_spotlight_interview(pg_temp.kept('pick'), '  https://example.org/interview-zq  '), true,
  'contest staff set the link');
select is(pg_temp.audit_count('writer_spotlight.interview') - (select interview from audit_before), 1,
  'setting the link is in the audit log');
select is((select interview_url from public.admin_writer_spotlights() where spotlight_id = pg_temp.kept('pick')),
  'https://example.org/interview-zq', 'staff see the link, trimmed');
select is(pg_temp.refusal($$ select public.admin_set_writer_spotlight_interview(pg_temp.kept('pick'), 'http://example.org/a') $$),
  '23514', 'a plain http address is refused');
select is(pg_temp.refusal($$ select public.admin_set_writer_spotlight_interview(pg_temp.kept('pick'), 'https://example.org/' || repeat('a', 500)) $$),
  '23514', 'a link over 500 characters is refused');
select is(public.admin_set_writer_spotlight_interview(gen_random_uuid(), 'https://example.org/a'), false,
  'a pick that isn''t there answers false');

/* ---------- 2. The hub's card ---------- */

-- The seed has no chapters, so adult_writer's first story gets a published one: a live work.
reset role;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'q477aa01', 1,
  'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now() - interval '1 day');
select pg_temp.sign_in(pg_temp.persona(7)::text);
select is((select interview_url from public.writers_hub_spotlight()), 'https://example.org/interview-zq',
  'members see the interview link on the card');
select ok((select story_count >= 1 and category_slug in (select slug from public.categories)
           from public.writers_hub_spotlight()),
  'the card names the writer''s main category and counts their live stories');

-- Making the seed story private takes it out of the count.
reset role;
create temporary table works_before on commit drop as
  select work_count from public.writer_live_works(pg_temp.persona(1));
grant select on works_before to authenticated;
update public.stories set visibility = 'private' where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in(pg_temp.persona(7)::text);
select is((select story_count from public.writers_hub_spotlight()), (select work_count - 1 from works_before),
  'a private story isn''t counted');
select is(pg_temp.refusal($$ select * from public.writer_live_works(pg_temp.persona(1)) $$), '42501',
  'writer_live_works is internal: a member can''t call it');

-- Clearing the link takes the button off.
select pg_temp.sign_in(pg_temp.persona(9)::text);
select public.admin_set_writer_spotlight_interview(pg_temp.kept('pick'), '  ');
select pg_temp.sign_in(pg_temp.persona(7)::text);
select is((select interview_url from public.writers_hub_spotlight()), null, 'an empty link takes it off');
reset role;
update public.stories set visibility = 'public' where id = '00000000-0000-4000-9000-000000000001';

/* ---------- 3. This week: comments on a paragraph, followers in total ---------- */

-- A chapter posted today on the seed story, the last one by place, for this part and the next.
alter table public.chapters disable trigger user;
alter table public.comments disable trigger user;
alter table public.follows_users disable trigger user;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', pg_temp.persona(1), 'hubdet01', 990, 'Titlu', 'x', 3,
  'published', 'Titlu', 'Text.', 1, now());
-- Three readers comment on a paragraph, one on the chapter as a whole, and the writer on a paragraph.
insert into public.comments (user_id, chapter_id, body, paragraph_key, paragraph_number)
select pg_temp.persona(author.number), chapters.id, 'Frumos.', author.paragraph_key, author.paragraph_number
from public.chapters,
  (values (2, 'p1', 1), (3, 'p1', 1), (7, 'p2', 2), (8, null, null), (1, 'p1', 1))
    as author (number, paragraph_key, paragraph_number)
where chapters.code = 'hubdet01';
-- Exactly three followers.
delete from public.follows_users where followed_user_id = pg_temp.persona(1);
insert into public.follows_users (user_id, followed_user_id, created_at)
select pg_temp.persona(follower), pg_temp.persona(1), now() - interval '30 days' from unnest(array[2, 3, 7]) as follower;

select pg_temp.sign_in(pg_temp.persona(1)::text);
select is(public.my_week_numbers() -> 'paragraph_comments', 'null'::jsonb,
  '3 readers'' comments on a paragraph answer null: fewer than 5, and the writer''s own doesn''t count');
select is(public.my_week_numbers() -> 'followers_total', 'null'::jsonb, '3 followers in total answer null');

reset role;
insert into public.comments (user_id, chapter_id, body, paragraph_key, paragraph_number)
select pg_temp.persona(author.number), chapters.id, 'Și mie.', 'p3', 3
from public.chapters, (values (8), (10)) as author (number) where chapters.code = 'hubdet01';
insert into public.follows_users (user_id, followed_user_id, created_at)
select pg_temp.persona(follower), pg_temp.persona(1), now() - interval '30 days' from unnest(array[8, 10]) as follower;

select pg_temp.sign_in(pg_temp.persona(1)::text);
select is((public.my_week_numbers() ->> 'paragraph_comments')::integer, 5,
  '5 readers'' comments on a paragraph show; a comment on the whole chapter isn''t one');
select is((public.my_week_numbers() ->> 'followers_total')::integer, 5,
  'followers in total count everyone, however long ago they followed');
select is((public.my_week_numbers() ->> 'followers')::integer, 0, 'while new followers count only the last 7 days');

/* ---------- 4. Readers waiting for the next chapter ---------- */

reset role;
delete from public.reading_positions where story_id = '00000000-0000-4000-9000-000000000001';
-- Three readers finished the last chapter.
insert into public.reading_positions (user_id, story_id, chapter_id, percent, furthest_percent, device_kind)
select pg_temp.persona(reader), chapters.story_id, chapters.id, 100, 100, 'phone'
from public.chapters, unnest(array[2, 3, 7]) as reader where chapters.code = 'hubdet01';

select pg_temp.sign_out();
select is(pg_temp.refusal($$ select public.my_story_readers_waiting('statia-meteo-seed01') $$), '42501',
  'a visitor who isn''t logged in is refused');
select pg_temp.sign_in(pg_temp.persona(1)::text);
select is(public.my_story_readers_waiting('statia-meteo-seed01'), null, '3 readers waiting answer null: fewer than 5');

-- Two more readers finish it; the writer and a reader who stopped half way don't count.
reset role;
insert into public.reading_positions (user_id, story_id, chapter_id, percent, furthest_percent, device_kind)
select pg_temp.persona(reader.number), chapters.story_id, chapters.id, reader.furthest, reader.furthest, 'computer'
from public.chapters, (values (8, 96), (10, 100), (1, 100), (15, 50)) as reader (number, furthest)
where chapters.code = 'hubdet01';

select pg_temp.sign_in(pg_temp.persona(1)::text);
select is(public.my_story_readers_waiting('statia-meteo-seed01'), 5,
  '5 readers who finished the last chapter show; the writer and a reader half way through don''t count');
select is(public.my_story_readers_waiting('no-such-story-zq'), 0, 'a story that isn''t there answers 0');
select pg_temp.sign_in(pg_temp.persona(7)::text);
select is(public.my_story_readers_waiting('statia-meteo-seed01'), 0,
  'another member asking about someone else''s story gets 0, never the writer''s number');

select * from finish();
rollback;
