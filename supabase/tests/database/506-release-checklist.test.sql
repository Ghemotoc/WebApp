-- Database tests for Robert's pre-release checklist (NEWLOOK-QA, 11 Dec 2026), the lines the
-- database decides and no earlier test proves on its own.
-- What it proves:
-- - a scheduled chapter leaks nowhere before its time: not in the story page's chapter list, not
--   through get_chapter(), and no follower notification; once the job publishes it, readers get it;
-- - a reported comment keeps its words for the moderators after its writer deletes it, and the
--   nightly purge leaves it alone while its case is open (checklist 5, "Reporting pipeline").
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- Signs in as a seed persona for the statements that follow.
create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;

-- What a reader gets back from get_chapter(), as text; a refusal counts as nothing at all.
create function pg_temp.chapter_as_reader(chapter_code text) returns text language plpgsql as $$
begin
  return coalesce(public.get_chapter('statia-meteo-seed01', chapter_code)::text, '');
exception when others then
  return '';
end;
$$;

-- 1. adult_writer schedules a new chapter for tomorrow; teacher follows adult_writer.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
create temporary table made as
  select (public.create_chapter('statia-meteo-seed01')) ->> 'code' as code;
grant select on made to authenticated;
create function pg_temp.code() returns text language sql as $$ select code from made $$;
select public.save_chapter_draft(pg_temp.code(), 'Release checklist secret', 'Words nobody may read yet.', 1);
select is((public.schedule_chapter(pg_temp.code(), now() + interval '1 day')) ->> 'outcome', 'ok',
  'the writer schedules the chapter for tomorrow');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.follow_writer('adult_writer', true);

-- 2. Before its time: nothing anywhere. The page itself answers null while the story has no
-- readable chapter yet, which hides the scheduled one too, so a missing page counts as hidden.
select ok(coalesce(public.get_story_page('statia-meteo-seed01')::text, '') not like '%Release checklist secret%',
  'before its time, the story page''s chapter list leaves the scheduled chapter out');
select ok(pg_temp.chapter_as_reader(pg_temp.code()) not like '%Words nobody may read yet%',
  'before its time, a follower can''t open the scheduled chapter by its address');
reset role;
select is((select count(*)::integer from public.notifications
    where user_id = '00000000-0000-4000-8000-000000000007'
      and chapter_id = (select id from public.chapters where code = pg_temp.code())), 0,
  'before its time, the follower has no notification about it');

-- 3. Its time comes: the job publishes it and readers get it.
update public.chapters set scheduled_for = now() - interval '1 second' where code = pg_temp.code();
select is(public.publish_due_chapters(), 1, 'the job publishes the chapter when its time comes');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select ok(public.get_story_page('statia-meteo-seed01')::text like '%Release checklist secret%',
  'once published, the story page lists the chapter for readers');
reset role;

-- 4. A reported comment keeps its words for the moderators.
insert into public.comments (user_id, chapter_id, body)
select '00000000-0000-4000-8000-000000000007', chapters.id, 'Release checklist reported words'
from public.chapters where code = pg_temp.code();
create temporary table reported as
  select id from public.comments where body = 'Release checklist reported words';
grant select on reported to authenticated;
create function pg_temp.comment_id() returns uuid language sql as $$ select id from reported $$;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.report_item('comment', pg_temp.comment_id()::text, 'harassment');
-- The comment's writer deletes it after the report.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.delete_comment(pg_temp.comment_id());
reset role;
select ok(public.reportable_item_summary('comment', pg_temp.comment_id()) like '%Release checklist reported words%',
  'after its writer deletes it, the moderators still read the reported comment''s words');
select ok(exists (select 1 from public.cases where item_type = 'comment' and item_id = pg_temp.comment_id()
    and status = 'open'), 'the report opened a case for the moderation queue');

-- 5. The nightly purge leaves a comment alone while its case is open, however old the delete.
update public.comments set deleted_at = now() - interval '400 days' where id = pg_temp.comment_id();
select public.purge_deleted_comments();
select ok(exists (select 1 from public.comments where id = pg_temp.comment_id()),
  'the purge keeps a deleted comment while its case is open');

select * from finish();
rollback;
