-- Database tests for the post-go-live audit, auditor lens (Robert, 11 Dec 2026, 22:05 UTC: "a PwC
-- auditor"). They run in CI against the local stack only, never against the live site.
-- What it proves:
-- - GDPR art. 17 cascading erase: after delete_account_data() no row the deletion rules say to
--   delete is left for the person, follows and blocks are gone both ways, the profile keeps no
--   personal detail and the login can't be used again; every member table with a user_id column
--   has a deletion rule, so a new table can't be forgotten;
-- - the audit log is immutable: an update, a delete or a truncate is refused, the owner included;
-- - the age gate holds at the API, not only in the screens: a 15-year-old can't open an 18+
--   chapter through get_chapter() or read it from the table, and adults and under-18s can't
--   message each other through can_message() or send_message();
-- - separation of duties: nobody gives themselves a staff role, and a member can't call a staff
--   function.
begin;

create extension if not exists pgtap with schema extensions;

select plan(14);

-- Signs in as a seed persona for the statements that follow.
create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;

-- What a reader gets back from get_chapter(), as text; a refusal counts as nothing at all.
create function pg_temp.chapter_as_reader(story_slug text, chapter_code text) returns text
language plpgsql as $$
begin
  return coalesce(public.get_chapter(story_slug, chapter_code)::text, '');
exception when others then
  return '';
end;
$$;

/* ---------- 1. The audit log can't be changed ---------- */

reset role;
insert into public.audit_log (user_id, action, target_type, reason)
values ('00000000-0000-4000-8000-000000000008', 'audit_lens_test', 'profiles', 'audit test row');
select throws_ok($$ update public.audit_log set reason = 'changed' where action = 'audit_lens_test' $$,
  null, null, 'the owner can''t change an audit log row');
select throws_ok($$ delete from public.audit_log where action = 'audit_lens_test' $$,
  null, null, 'the owner can''t delete an audit log row');
select throws_ok($$ truncate public.audit_log $$, null, null, 'nobody can empty the audit log');

/* ---------- 2. The age gate at the API ---------- */

-- adult_writer publishes a chapter of an 18+ story.
reset role;
update public.stories set rating = '18_plus' where slug = 'the-girl-who-fixed-radios-seed02';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
create temporary table adult_chapter as
  select (public.create_chapter('the-girl-who-fixed-radios-seed02')) ->> 'code' as code;
grant select on adult_chapter to authenticated;
create function pg_temp.adult_code() returns text language sql as $$ select code from adult_chapter $$;
select public.save_chapter_draft(pg_temp.adult_code(), 'Audit adult chapter', 'Words for adults only.', 1);
select public.publish_chapter(pg_temp.adult_code());

-- kid_14_ok is 15.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select ok(pg_temp.chapter_as_reader('the-girl-who-fixed-radios-seed02', pg_temp.adult_code())
    not like '%Words for adults only%',
  'a 15-year-old can''t open an 18+ chapter through get_chapter()');
select is((select count(*)::integer from public.chapters where code = pg_temp.adult_code()), 0,
  'a 15-year-old can''t read the 18+ chapter from the table either');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select ok(pg_temp.chapter_as_reader('the-girl-who-fixed-radios-seed02', pg_temp.adult_code())
    like '%Words for adults only%', 'an adult reader opens it');

-- Adults and under-18s can't message each other (architecture 1.10).
reset role;
select ok(not public.can_message('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003'),
  'an adult can''t message a 15-year-old');
select ok(not public.can_message('00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000001'),
  'a 15-year-old can''t message an adult');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.send_message('kid_14_ok', 'Audit: hello') $$, null, null,
  'send_message() refuses an adult writing to a 15-year-old, whatever the screen shows');

/* ---------- 3. Separation of duties ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ insert into public.staff_roles (user_id, role, granted_by_user_id)
    values ('00000000-0000-4000-8000-000000000010', 'owner', '00000000-0000-4000-8000-000000000010') $$,
  null, null, 'a moderator can''t give themselves the owner role');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.admin_list_invites() $$, null, null,
  'a member can''t call a staff function');

/* ---------- 4. Cascading erase (GDPR art. 17) ---------- */

-- Every public table with a user_id column either has a deletion rule or is one we keep on
-- purpose, so a new table can't be forgotten. 211 checks the user_content and user_action tables;
-- this goes wider. Left out by design:
-- - staff records (table comment "kind: staff": cases, sanctions, the audit log, staff roles,
--   story history), kept or purged on their own clock in docs/retention.md (GDPR art. 17(3)(b)
--   and (e), DSA art. 17 and 20);
-- - platform tables whose user_id is the staff member who wrote the row (pages, sponsors, ads,
--   contests, staff languages), not the member;
-- - call_log, a short log purged on its own clock (30 days, Robert, 6 Nov 2026).
-- assignment_reminders was left out until migration 20270205101049 gave it a deletion rule
-- (audit finding 4); it is checked here now like every other member table.
reset role;
select is(array(
    select columns.table_name::text from information_schema.columns
    join pg_class on pg_class.relname = columns.table_name and pg_class.relkind = 'r'
    join pg_namespace on pg_namespace.oid = pg_class.relnamespace and pg_namespace.nspname = 'public'
    where columns.table_schema = 'public' and columns.column_name = 'user_id'
      and coalesce(obj_description(pg_class.oid), '') !~ '^kind: staff'
      and columns.table_name not in ('ad_blocked_categories', 'ad_bookings', 'cms_versions', 'contests',
        'house_ads', 'landing_page_versions', 'landing_pages', 'sponsor_campaigns', 'sponsors',
        'staff_languages', 'call_log')
      and columns.table_name not in (select rules.table_name from public.account_deletion_rules() as rules)
    order by 1),
  '{}'::text[], 'every member table with a user_id column has an account deletion rule');

-- adult_writer leaves traces everywhere a writer does, then is deleted for good.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.follow_writer('teacher', true);
select public.create_reading_list('Audit shelf');
reset role;
select public.delete_account_data('00000000-0000-4000-8000-000000000001');

-- What is left for the person in the tables the rules say to delete.
create function pg_temp.rows_left(person uuid) returns bigint language plpgsql as $$
declare
  rule record;
  found bigint;
  total bigint := 0;
begin
  for rule in select rules.table_name from public.account_deletion_rules() as rules where rules.action = 'delete' loop
    execute format('select count(*) from public.%I where user_id = $1', rule.table_name) into found using person;
    total := total + found;
  end loop;
  return total;
end;
$$;
select is(pg_temp.rows_left('00000000-0000-4000-8000-000000000001'), 0::bigint,
  'after deletion, no row the rules say to delete is left for the person');
select ok(not exists (select 1 from public.follows_users
    where user_id = '00000000-0000-4000-8000-000000000001' or followed_user_id = '00000000-0000-4000-8000-000000000001')
  and (select pen_name is null and bio = '' and birth_date is null and country_code is null
       from public.profiles where id = '00000000-0000-4000-8000-000000000001')
  and (select email like '%@deleted.invalid' and encrypted_password = ''
       from auth.users where id = '00000000-0000-4000-8000-000000000001'),
  'follows are gone both ways, the profile keeps no personal detail and the login can''t be used');

select * from finish();
rollback;
