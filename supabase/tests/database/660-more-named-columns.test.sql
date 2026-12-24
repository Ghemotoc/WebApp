-- Database tests for the columns members and visitors read of thirteen more tables, and the guard for every
-- table (S1-E10-32; GDPR art. 5(1)(f), 25 and 32).
-- What it proves:
-- - which staff member did something, and why a tag was refused, is closed to members and visitors;
-- - every other column of these tables is still open, so the pages and the data copy work as before;
-- - a visitor still reads the tags with their names, and the safety contacts;
-- - guard: no column named ..._by_user_id is open to a member or a visitor in any table, apart from the
--   exceptions named here with their reason; and the guard itself finds such a column when there is one.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-4000-8000-0000000000' || persona,
           'role', 'authenticated')::text, true);
$$;

/* ---------- 1. What is closed, and only that ---------- */

create temporary table closed_columns (table_name text, column_name text);
insert into closed_columns values
  ('certificates', 'revoked_by_user_id'), ('chapter_revisions', 'created_by_user_id'),
  ('class_point_gifts', 'removed_by_user_id'), ('contest_entries', 'disqualified_by_user_id'),
  ('customisation_change_requests', 'requested_by_user_id'), ('forum_threads', 'locked_by_user_id'),
  ('home_comment_picks', 'picked_by_user_id'), ('report_detail_requests', 'requested_by_user_id'),
  ('writer_spotlights', 'updated_by_user_id'), ('learning_path_steps', 'updated_by_user_id'),
  ('tags', 'decided_by_user_id'), ('tags', 'decision_reason'), ('tag_names', 'named_by_user_id'),
  ('safety_contacts', 'last_checked_by_user_id'),
  -- The inside notes of the contacts (S1-E10-35, database test 665).
  ('safety_contacts', 'note'), ('safety_contacts', 'confidence'), ('safety_contacts', 'checked_by');

-- The columns of these tables that a role can't read.
create function pg_temp.closed_for(reader text) returns table (table_name text, column_name text) language sql as $$
  select tables.relname::text, attributes.attname::text
  from pg_catalog.pg_class as tables
  join pg_catalog.pg_attribute as attributes on attributes.attrelid = tables.oid
    and attributes.attnum > 0 and not attributes.attisdropped
  where tables.relnamespace = 'public'::regnamespace
    and tables.relname in (select closed_columns.table_name from closed_columns)
    and not has_column_privilege(reader, tables.oid, attributes.attnum, 'SELECT');
$$;
select set_eq($$ select * from pg_temp.closed_for('authenticated') $$, 'select * from closed_columns',
  'members read every column of these tables but the listed ones');
select set_eq(
  $$ select * from pg_temp.closed_for('anon') where table_name in ('tags', 'tag_names', 'safety_contacts') $$,
  $$ select * from closed_columns where table_name in ('tags', 'tag_names', 'safety_contacts') $$,
  'and visitors the same three tables, with the same columns closed');

/* ---------- 2. As a member and as a visitor ---------- */

-- The seed story's writer has a thread that a moderator locked.
insert into public.forum_threads (user_id, forum_id, title, locked_at, locked_by_user_id, lock_reason)
  select '00000000-0000-4000-8000-000000000001', forums.id, 'A locked thread', now(),
    '00000000-0000-4000-8000-000000000010', 'Off topic'
  from public.forums order by forums.created_at limit 1;

select pg_temp.sign_in('01');
select is((select lock_reason from public.forum_threads where title = 'A locked thread'), 'Off topic',
  'a member reads why their thread was locked');
select throws_ok($$ select locked_by_user_id from public.forum_threads $$, '42501', null, 'denied: who locked it');
select is((public.my_data_export() #> '{tables,forum_threads}')::text like '%Off topic%', true,
  'and their data copy still has the thread');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select isnt_empty($$ select tags.name, tag_names.name from public.tags
    join public.tag_names on tag_names.tag_id = tags.id where tags.status = 'approved' $$,
  'a visitor reads the tags with their names');
select isnt_empty('select * from public.safety_contacts_for(''RO'')', 'and the safety contacts');
select throws_ok('select decided_by_user_id from public.tags', '42501', null, 'denied: who approved a tag');
select throws_ok('select last_checked_by_user_id from public.safety_contacts', '42501', null, 'denied: who checked a contact');
reset role;

/* ---------- 3. Guard ---------- */

-- Open on purpose, with the reason. Everything else ending in _by_user_id is for staff.
create temporary table open_on_purpose (table_name text, column_name text, why text);
insert into open_on_purpose values
  ('staff_roles', 'granted_by_user_id', 'a staff member sees who gave them their own role'),
  ('staff_permissions', 'granted_by_user_id', 'a staff member sees who gave them their own permission'),
  ('staff_custom_role_holders', 'granted_by_user_id', 'a staff member sees who gave them their own custom role'),
  ('staff_interns', 'marked_by_user_id', 'a staff member sees who marked them as an intern');

/**
 * The open staff columns that no exception names, as "table.column".
 *
 * A column counts as open when members or visitors hold SELECT on it and at least one policy lets someone
 * other than staff read rows. A policy is for staff only when it asks staff_may() or may_see_case() (or lets
 * nobody in) and has no other way in: no "or", and nothing about whose row it is.
 */
create function pg_temp.open_staff_columns() returns text language sql as $$
  select coalesce(string_agg(distinct tables.relname || '.' || attributes.attname, ', '), '')
  from pg_catalog.pg_class as tables
  join pg_catalog.pg_attribute as attributes on attributes.attrelid = tables.oid
    and attributes.attnum > 0 and not attributes.attisdropped and attributes.attname like '%\_by\_user\_id'
  cross join (values ('anon'), ('authenticated')) as roles (role_name)
  where tables.relnamespace = 'public'::regnamespace and tables.relkind in ('r', 'p', 'v', 'm')
    and has_column_privilege(roles.role_name, tables.oid, attributes.attnum, 'SELECT')
    -- A view, and a table without row-level security, has no policy to look at: it always counts.
    and (not tables.relrowsecurity or exists (
      select 1 from pg_catalog.pg_policy as policies
      cross join lateral pg_get_expr(policies.polqual, policies.polrelid) as condition
      where policies.polrelid = tables.oid and policies.polcmd in ('r', '*')
        and condition <> 'false'
        and (condition !~ '(staff_may|may_see_case)\(' or condition ~ 'auth\.uid\(\)' or condition ~ '\mOR\M')))
    and not exists (select 1 from open_on_purpose
      where open_on_purpose.table_name = tables.relname and open_on_purpose.column_name = attributes.attname);
$$;

select is(pg_temp.open_staff_columns(), '', 'no table opens a staff member''s ID to members or visitors');
select is((select count(*)::integer from open_on_purpose
    where not exists (select 1 from information_schema.columns
      where columns.table_schema = 'public' and columns.table_name = open_on_purpose.table_name
        and columns.column_name = open_on_purpose.column_name)), 0, 'every exception still exists');

-- The guard finds a new table that opens such a column.
create table public.guard_example (id uuid, user_id uuid, handled_by_user_id uuid);
alter table public.guard_example enable row level security;
grant select on public.guard_example to authenticated;
create policy guard_example_select_own on public.guard_example for select to authenticated
  using (user_id = (select auth.uid()));
select is(pg_temp.open_staff_columns(), 'guard_example.handled_by_user_id', 'and a new open one fails the guard');

select * from finish();
rollback;
