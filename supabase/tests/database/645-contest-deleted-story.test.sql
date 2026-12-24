-- Database tests for a contest entry whose story was deleted (S1-E11-91; Laura, LEGAL, 23 Dec 2026).
-- What it proves:
-- - when the writer deletes the story, the staff list says so, the entry can't place and isn't counted;
-- - a winner whose story is deleted is not enough to publish the results, is not named in them, gets no
--   prize and no certificate;
-- - when the writer undoes the deletion the entry counts again, with the placing it had, and staff can
--   issue the certificate;
-- - an entry that staff disqualified stays disqualified, whatever happens to its story.
-- No new policies or tables: the contest tables' policies are tested in 265 and 266.
-- Personas: adult_writer (…01), teen_17 (…02), kid_14_ok (…03), admin (…09).
-- Test data: a closed contest on its live landing page and three entries inserted directly; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(19);

create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true), set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-0000000000' || persona || '", "role": "authenticated"}', true);
$$;
-- The hint of the error a statement raises, or 'ok' when it doesn't raise.
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return 'ok';
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return raised_hint;
end;
$$;

create temporary table kept (label text primary key, id uuid) on commit drop;
grant all on kept to authenticated, anon;
create function pg_temp.id_of(wanted text) returns uuid language sql as $$ select id from kept where label = wanted $$;
-- One seed story's address, by its writer's number; the writer needs it to delete and restore.
create function pg_temp.slug_of(persona text) returns text language sql security definer as $$
  select slug from public.stories where id = ('00000000-0000-4000-9000-0000000000' || persona)::uuid;
$$;
-- What staff read about one entry.
create function pg_temp.status_of(label text) returns text language sql as $$
  select entry ->> 'status' from jsonb_array_elements(public.admin_contest_entries(pg_temp.id_of('contest'))) as entry
  where entry ->> 'id' = pg_temp.id_of(label)::text;
$$;
-- The public results as "placing pen name": how many, and the count and winner on the results list.
create function pg_temp.results() returns integer language sql security definer as $$
  select jsonb_array_length(public.contest_results_json(landing_page_id, '{}'::jsonb))
  from public.contests where id = pg_temp.id_of('contest');
$$;
create function pg_temp.listed() returns text language sql as $$
  select entry_count || ' ' || (winner_name <> '')::text from public.contests_with_results()
  where contest_id = pg_temp.id_of('contest');
$$;
create function pg_temp.certificates_of(persona text) returns integer language sql security definer as $$
  select count(*)::integer from public.certificates where contest_id = pg_temp.id_of('contest')
    and user_id = ('00000000-0000-4000-8000-0000000000' || persona)::uuid;
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- A contest whose entries closed yesterday, on a live landing page.
with page as (
  insert into public.landing_pages (slug, page_type) values ('concurs-text-sters', 'contest') returning id
), version as (
  insert into public.landing_page_versions (page_id, status, content, show_from, published_at)
  select page.id, 'published', jsonb_build_object('theme', 'gold', 'blocks', jsonb_build_array(
    '{"id": "h", "kind": "hero", "ro": {"title": "Concurs", "intro": ""}, "en": {"title": "Contest", "intro": ""}}'::jsonb)),
    public.romania_today(), now()
  from page returning page_id
), contest as (
  insert into public.contests (landing_page_id, name_ro, name_en, entries_open_on, entries_close_on, results_on,
    age_groups, market_codes, language_codes, opened_at)
  select version.page_id, 'Concursul', 'The contest', public.romania_today() - 10, public.romania_today() - 1,
    public.romania_today() + 10, array['13_to_15', '16_to_17', '18_plus'], array['RO'], array['ro'], now()
  from version returning id
)
insert into kept (label, id) select 'contest', contest.id from contest;
with added as (
  insert into public.contest_entries (user_id, contest_id, story_id, status, disqualified_at)
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid, pg_temp.id_of('contest'),
    ('00000000-0000-4000-9000-0000000000' || persona)::uuid, wanted_status,
    case when wanted_status = 'disqualified' then now() end
  from (values ('01', 'valid'), ('02', 'disqualified'), ('03', 'valid')) as entries (persona, wanted_status)
  returning id, user_id
)
insert into kept (label, id) select right(user_id::text, 2), id from added;

/* ---------- 1. The writer deletes the story ---------- */

select pg_temp.sign_in('09');
select is(pg_temp.hint_of($$select public.admin_set_contest_placing(pg_temp.id_of('01'), 'winner')$$), 'ok',
  'staff choose the winner');
select pg_temp.sign_in('01');
select is(public.delete_my_story(pg_temp.slug_of('01')) ->> 'outcome', 'ok', 'then the writer deletes the story');
select pg_temp.sign_in('09');
select is(pg_temp.status_of('01'), 'story_deleted', 'the staff list says so');
select is(pg_temp.hint_of($$select public.admin_set_contest_placing(pg_temp.id_of('01'), 'finalist')$$),
  'story_deleted', 'the entry can''t be placed');
select is(pg_temp.hint_of($$select public.admin_publish_contest_results(pg_temp.id_of('contest'))$$), 'no_winner',
  'and the results need another winner');

/* ---------- 2. Results without it ---------- */

select public.admin_set_contest_placing(pg_temp.id_of('03'), 'winner');
select is(pg_temp.hint_of($$select public.admin_publish_contest_results(pg_temp.id_of('contest'))$$), 'ok',
  'with another winner they go out');
select is(pg_temp.results(), 1, 'naming only the winner whose story is there');
select is(pg_temp.listed(), '1 true', 'and counting only that entry');
select is(pg_temp.hint_of($$select public.admin_mark_contest_prize_sent(pg_temp.id_of('01'), true)$$),
  'story_deleted', 'the deleted story gets no prize');
select is(public.admin_issue_contest_certificates(pg_temp.id_of('contest')) ->> 'issued', '1', 'one certificate goes out');
select is(pg_temp.certificates_of('01'), 0, 'none to the writer who deleted the story');

/* ---------- 3. The writer undoes it ---------- */

select pg_temp.sign_in('01');
select is(public.restore_my_story(pg_temp.slug_of('01')) ->> 'outcome', 'ok', 'the writer brings the story back');
select pg_temp.sign_in('09');
select is(pg_temp.status_of('01'), 'valid', 'the entry counts again');
select is(pg_temp.results(), 2, 'with the placing it had');
select is(pg_temp.listed(), '2 true', 'also in the count');
select is(public.admin_issue_contest_certificates(pg_temp.id_of('contest')) ->> 'issued', '1',
  'and issuing again gives the certificate');

/* ---------- 4. A disqualified entry ---------- */

-- This account can only read, so the test deletes and restores the story directly.
reset role;
update public.stories set deleted_at = now() where id = '00000000-0000-4000-9000-000000000002';
select pg_temp.sign_in('09');
select is(pg_temp.status_of('02'), 'disqualified', 'an entry staff disqualified stays that way when its story is deleted');
reset role;
update public.stories set deleted_at = null where id = '00000000-0000-4000-9000-000000000002';
select pg_temp.sign_in('09');
select is(pg_temp.status_of('02'), 'disqualified', 'and when the story comes back');
select is(pg_temp.hint_of($$select public.admin_set_contest_placing(pg_temp.id_of('02'), 'winner')$$), 'not_valid',
  'so it can''t win');

select * from finish();
rollback;
