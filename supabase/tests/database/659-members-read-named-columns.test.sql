-- Database tests for the columns members read of their appeals, story restrictions and pictures (S1-E10-31;
-- GDPR art. 5(1)(f), 25 and 32).
-- What it proves:
-- - a member reads the outcome of their appeal and the dates of a restriction, and no other column;
-- - the pages still get what they show, through their functions, for the member and for staff;
-- - a restriction from a case names the case, and the note stays on the case;
-- - Download my data gives that restriction without a reason, and one set on the story page with it;
-- - a removed picture looks the same to its uploader whatever staff did with it, in the API and in the data copy;
-- - guard: no column named …_by_user_id and no listed staff column of the three tables is open to anyone.
begin;

create extension if not exists pgtap with schema extensions;

select plan(23);

create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-4000-8000-0000000000' || persona,
           'role', 'authenticated')::text, true);
$$;
create temporary table named (label text primary key, id uuid, reference text);
grant select on named to authenticated;
create function pg_temp.id_of(wanted text) returns uuid language sql as $$ select id from named where label = wanted $$;

-- The seed story of adult_writer (…01) gets a published chapter, so another member can report it.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'namedco1', 1,
  'Unu', 'x', 4, 'published', 'Unu', 'Drumul pleacă din Armadia.', 4, now());
update public.stories set first_published_at = now(), last_chapter_published_at = now()
  where id = '00000000-0000-4000-9000-000000000001';

/* ---------- 1. A case restricts a story, and the writer appeals ---------- */

select pg_temp.sign_in('02');
select public.report_item('story', '00000000-0000-4000-9000-000000000001', 'spam', 'The same story again.');
reset role;
insert into named select 'case', cases.id, cases.reference from public.cases
  where item_type = 'story' and item_id = '00000000-0000-4000-9000-000000000001' and status = 'open';

select pg_temp.sign_in('10');
select public.admin_decide_case(pg_temp.id_of('case'), 'restrict', 'NOTE FOR STAFF', null, 'Words for the writer.');
reset role;
insert into named select 'statement', id, reference from public.statements_of_reasons where case_id = pg_temp.id_of('case');
select is((select reason from public.story_restrictions where story_id = '00000000-0000-4000-9000-000000000001'),
  (select 'Decided in case ' || reference || '. The note is on the case.' from public.cases where id = pg_temp.id_of('case')),
  'a restriction from a case names the case');
select is((select note from public.case_actions where case_id = pg_temp.id_of('case')), 'NOTE FOR STAFF',
  'and the note is on the case');

select pg_temp.sign_in('01');
select public.submit_appeal((select reference from named where label = 'statement'), 'It is not spam.');
reset role;
insert into named select 'appeal', id from public.appeals where statement_id = pg_temp.id_of('statement');

/* ---------- 2. What the writer reads ---------- */

select pg_temp.sign_in('01');
select is(public.my_data_export() #> '{tables,held_about_you,story_restrictions,0,reason}', 'null'::jsonb,
  'their data gives the restriction without a reason of its own');
select is((public.my_data_export())::text like '%NOTE FOR STAFF%', false, 'and the note is nowhere in it');
select is((public.my_data_export())::text like '%Words for the writer.%', true, 'the statement of reasons is');
select is((select count(*)::integer from public.story_restrictions where lifted_at is null), 1,
  'allowed: story_restrictions_select_own: they read the restriction and its dates');
select throws_ok('select reason from public.story_restrictions', '42501', null, 'denied: the reason');
select throws_ok('select * from public.story_restrictions', '42501', null, 'denied: every column at once');

select pg_temp.sign_in('08');
select public.admin_decide_appeal(pg_temp.id_of('appeal'), 'overturned', 'SECOND NOTE', 'You were right.');
select is((select decision_note from public.admin_appeals_queue('overturned') where id = pg_temp.id_of('appeal')), 'SECOND NOTE',
  'staff who decide appeals still read the note in the queue');
select pg_temp.sign_in('01');
select results_eq('select status::text, message_to_person from public.appeals',
  $$ values ('overturned', 'You were right.') $$,
  'allowed: appeals_select_own: they read the outcome and the message');
select throws_ok('select decision_note from public.appeals', '42501', null, 'denied: the note');
select throws_ok('select decided_by_user_id from public.appeals', '42501', null, 'denied: who decided');
select pg_temp.sign_in('02');
select is((select count(*)::integer from public.appeals), 0, 'denied: appeals_select_own: nobody else''s appeal');

/* ---------- 3. A restriction set on the story page keeps its reason in the data copy ---------- */

select pg_temp.sign_in('08');
select public.admin_set_story_visibility('00000000-0000-4000-9000-000000000001', 'restricted', 'community_rules',
  'Links in every chapter.');
select pg_temp.sign_in('01');
select is((public.my_data_export() #> '{tables,held_about_you,story_restrictions}')::text like '%Links in every chapter.%',
  true, 'the reason they were given on the story page stays in their data');
reset role;

/* ---------- 4. Two removed pictures: a plain one, and one with every staff column filled ---------- */

insert into public.picture_checks (user_id, bucket, path, kind, status) values
  ('00000000-0000-4000-8000-000000000001', 'avatars', 'r659/plain.png', 'avatar', 'removed'),
  ('00000000-0000-4000-8000-000000000001', 'avatars', 'r659/staff.png', 'avatar', 'removed'),
  ('00000000-0000-4000-8000-000000000001', 'avatars', 'r659/old.png', 'avatar', 'removed');
update public.picture_checks set status = 'removed', uploader_ip_scrambled = repeat('a', 64),
    uploader_ip_period = '2026-12', created_at = case when path = 'r659/old.png' then now() - interval '31 days' else now() end
  where path like 'r659/%';
update public.picture_checks set flags = '{"match": true}', provider = 'PROVIDER NAME', file_sha256 = repeat('b', 64),
    case_id = pg_temp.id_of('case'), preserve_until = now() + interval '90 days', attempts = 3, checked_at = now()
  where path = 'r659/staff.png';

select pg_temp.sign_in('01');
create temporary table exported on commit drop as
  select picture from jsonb_array_elements(public.my_data_export() #> '{tables,picture_checks}') as picture;
select is((select count(*)::integer from exported where picture ->> 'path' like 'r659/%'), 3,
  'the data copy has their pictures');
select is((select picture - 'id' - 'path' from exported where picture ->> 'path' = 'r659/staff.png'),
  (select picture - 'id' - 'path' from exported where picture ->> 'path' = 'r659/plain.png'),
  'and the two removed pictures look the same in it');
select is((select picture ->> 'uploader_ip_scrambled' from exported where picture ->> 'path' = 'r659/plain.png'),
  repeat('a', 64), 'the scrambled address is there for a picture under 30 days old');
select is((select picture -> 'uploader_ip_scrambled' from exported where picture ->> 'path' = 'r659/old.png'),
  'null'::jsonb, 'and empty for an older one');
select is((select count(distinct (bucket, status, kind, story_id, deleted_at))::integer from public.picture_checks
  where path in ('r659/plain.png', 'r659/staff.png')), 1,
  'allowed: picture_checks_select_own: the open columns are the same for both');
select throws_ok('select file_sha256 from public.picture_checks', '42501', null, 'denied: the fingerprint');
select throws_ok('select case_id, flags from public.picture_checks', '42501', null, 'denied: the case and the flags');
reset role;

/* ---------- 5. Guard ---------- */

-- Staff columns whose name doesn't end in _by_user_id. Add a column here when a table gets another one.
create temporary table staff_columns (table_name text, column_name text);
insert into staff_columns values ('appeals', 'decision_note'), ('appeals', 'original_decider_user_id'),
  ('appeals', 'decided_by_original_decider'), ('appeals', 'owner_reviewed_at'), ('story_restrictions', 'reason'),
  ('picture_checks', 'flags'), ('picture_checks', 'provider'), ('picture_checks', 'attempts'),
  ('picture_checks', 'checked_at'), ('picture_checks', 'file_sha256'), ('picture_checks', 'case_id'),
  ('picture_checks', 'preserve_until'), ('picture_checks', 'uploader_ip_scrambled'),
  ('picture_checks', 'uploader_ip_period');
select is((select coalesce(string_agg(columns.table_name || '.' || columns.column_name, ', '), '')
    from information_schema.columns
    cross join (values ('anon'), ('authenticated')) as roles (role_name)
    where columns.table_schema = 'public' and columns.table_name in ('appeals', 'story_restrictions', 'picture_checks')
      and (columns.column_name like '%\_by\_user\_id'
        or (columns.table_name, columns.column_name) in (select table_name, column_name from staff_columns))
      and has_column_privilege(roles.role_name, format('public.%I', columns.table_name), columns.column_name, 'SELECT')),
  '', 'no staff column of the three tables is open to members or visitors');
select is((select count(*)::integer from staff_columns
    where not exists (select 1 from information_schema.columns
      where columns.table_schema = 'public' and columns.table_name = staff_columns.table_name
        and columns.column_name = staff_columns.column_name)), 0,
  'and every listed column exists, so a renamed one can''t slip through');

select * from finish();
rollback;
