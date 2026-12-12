-- Database tests for the post-go-live audit, large-platform engineer lens (Robert, 11 Dec 2026,
-- 22:05 UTC: "a Meta engineer"). They run in CI against the local stack only, never against the
-- live site. What it proves:
-- - notification fan-out: a new chapter reaches every follower exactly once, a second run of the
--   job sends nothing more, and one run takes a bounded batch with SKIP LOCKED, so a big writer
--   can't flood the queue or block other workers (no thundering herd);
-- - kill switches and graceful degradation: a missing flag counts as off, and switching picture
--   uploads off refuses an uploaded cover at once while drawn covers keep working;
-- - cold-start fairness and spam: the story score never reads downvotes, so a pile-on of private
--   downvotes can't bury a new writer;
-- - telemetry accuracy: a read adds exactly one, the writer's own reads are left out, an unknown
--   source is filed as "other", and no read table keeps who read;
-- - cache invalidation: changing a story marks its link preview card due again.
-- Pre-viral hash matching is for pictures only (CLAUDE.md rule 19, no automated text moderation):
-- the picture check's own tests cover it (S1-E10-05).
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

-- Signs in as a seed persona for the statements that follow.
create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;

-- Codes made below, kept where every role in the test can read them.
create temporary table made (label text primary key, value text);
grant select, insert on made to authenticated;
create function pg_temp.made_value(wanted text) returns text language sql as $$
  select value from made where label = wanted
$$;

/* ---------- 1. Notification fan-out ---------- */

-- Two readers follow adult_writer, who then publishes a chapter and tells followers.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.follow_writer('adult_writer', true);
select pg_temp.sign_in('00000000-0000-4000-8000-000000000015');
select public.follow_writer('adult_writer', true);
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into made select 'chapter', (public.create_chapter('statia-meteo-seed01')) ->> 'code';
select public.save_chapter_draft(pg_temp.made_value('chapter'), 'Fan-out chapter', 'Words for every follower.', 1);
select public.publish_chapter(pg_temp.made_value('chapter'), false, true);

reset role;
select public.run_notification_jobs();
select is(public.run_notification_jobs(), 0, 'a second run of the notification job finds nothing left to send');

create temporary table chapter_notifications as
  select notifications.user_id, count(*)::integer as how_many
  from public.notifications
  join public.chapters on chapters.id = notifications.chapter_id
  where chapters.code = pg_temp.made_value('chapter') and notifications.kind = 'new_chapter'
  group by notifications.user_id;
select ok((select count(*) from chapter_notifications where user_id in
    ('00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000015')) = 2,
  'every follower hears about the new chapter');
select is((select coalesce(max(how_many), 0) from chapter_notifications), 1,
  'nobody hears about the same chapter twice');
select ok(not exists (select 1 from chapter_notifications where user_id = '00000000-0000-4000-8000-000000000001'),
  'the writer isn''t told about their own chapter');
select ok((select prosrc from pg_proc where proname = 'run_notification_jobs') ~* 'limit 500'
    and (select prosrc from pg_proc where proname = 'run_notification_jobs') ~* 'skip locked',
  'one run takes a bounded batch and skips jobs another worker holds');

/* ---------- 2. Kill switches ---------- */

select ok(not public.is_feature_enabled('audit_no_such_flag'), 'a flag nobody made counts as off');
update public.feature_flags set is_enabled = false where key = 'picture_uploads';
select throws_ok($$ select public.check_story_cover('{"kind": "upload", "tall_path": "x.png"}'::jsonb) $$,
  '0A000', null, 'with picture uploads switched off, an uploaded cover is refused at once');
select lives_ok($$ select public.check_story_cover('{"kind": "automatic"}'::jsonb) $$,
  'automatic covers keep working while uploads are off');

/* ---------- 3. Cold-start fairness ---------- */

select ok((select prosrc from pg_proc where proname = 'compute_story_scores') !~* 'downvote'
    and (select prosrc from pg_proc where proname = 'story_signals') !~* 'downvote',
  'the story score never reads downvotes, so a pile-on can''t bury a new writer');

/* ---------- 4. Telemetry accuracy ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.record_chapter_read('statia-meteo-seed01', pg_temp.made_value('chapter'), 'discover');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.record_chapter_read('statia-meteo-seed01', pg_temp.made_value('chapter'), 'discover');
select public.record_chapter_read('statia-meteo-seed01', pg_temp.made_value('chapter'), 'made-up-source');
reset role;
select is((select sum(total)::integer from public.chapter_reads
    where chapter_id = (select id from public.chapters where code = pg_temp.made_value('chapter'))), 2,
  'two reads by a reader count two, and the writer''s own read counts none');
select is(array(select read_source || ':' || total from public.chapter_reads_by_source
    where chapter_id = (select id from public.chapters where code = pg_temp.made_value('chapter'))
    order by read_source),
  array['discover:1', 'other:1'], 'an unknown source is filed as other');
select is(array(
    select columns.table_name || '.' || columns.column_name from information_schema.columns
    where columns.table_schema = 'public' and columns.table_name like 'chapter\_reads%'
      and columns.column_name like '%user%'
    order by 1),
  '{}'::text[], 'no read table keeps who read');

/* ---------- 5. Cache invalidation ---------- */

update public.link_cards set stale = false
where subject_kind = 'story' and subject_id = (select id from public.stories where slug = 'statia-meteo-seed01');
update public.stories set title = 'Stația meteo (audit)' where slug = 'statia-meteo-seed01';
select ok(exists (select 1 from public.link_cards
    where subject_kind = 'story' and stale
      and subject_id = (select id from public.stories where slug = 'statia-meteo-seed01')),
  'changing a story marks its link preview card due again');

select * from finish();
rollback;
