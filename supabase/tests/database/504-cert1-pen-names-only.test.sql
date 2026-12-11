-- Database tests for certificates that print pen names only (CERT-1; Robert, 11 Dec 2026, 14:11
-- UTC: "the teacher can export the diplomas with real names, but pupils only get it with their
-- pen name (which can be real name if they so choose) or username"; DESIGN canvas Version 55).
-- What it proves:
-- - a pupil without a pen name gets '@' plus the username, on their own list and on the check;
-- - a pupil with a pen name gets the pen name;
-- - the teacher's list carries what the "Export with real names" sheets draw: the certificate's
--   ID, each pupil's @username and shown name, class, school, teacher and signatory, and never a
--   real name (allowed for the class's teacher; another member is refused: denied);
-- - the nightly retention run no longer has a certificate names step.
-- No table or policy is added. Personas: adult_writer (…01), pending_check (…05), teacher (…07),
-- moderator (…10, Schools). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(11);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The hint a statement raises, or null when it runs.
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return raised_hint;
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

create temporary table kept (name text primary key, value text) on commit drop;
grant all on kept to anon, authenticated;

/* ---------- Set-up: one pupil without a pen name, one with ---------- */

update public.profiles set pen_name = null where id = '00000000-0000-4000-8000-000000000005';
update public.profiles set pen_name = 'Lia Scrie' where id = '00000000-0000-4000-8000-000000000001';

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select public.admin_create_class_space('teacher', 'Clasa a VIII-a', 'Școala Gimnazială nr. 5', 'Cercul de scriere.');
insert into kept select 'invite', public.make_class_invite('clasa-a-viii-a', 30, 30) ->> 'code';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000005');
select public.join_class_space((select value from kept where name = 'invite'));
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.join_class_space((select value from kept where name = 'invite'));
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.issue_class_certificates('clasa-a-viii-a', 'Cercul 2027',
  '[{"handle": "pending_check", "result": "winner"}, {"handle": "adult_writer", "result": "finalist"}]');
select pg_temp.as_postgres();
insert into kept select 'code', code from public.certificates where user_id = '00000000-0000-4000-8000-000000000005';

/* ---------- 1. The name each certificate prints ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000005');
select is(public.my_certificates() -> 0 ->> 'pen_name', '@pending_check',
  'a pupil without a pen name gets @username on their certificate');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select item ->> 'pen_name' from jsonb_array_elements(public.my_certificates()) as item
           where item ->> 'programme_name' = 'Cercul 2027'), 'Lia Scrie',
  'a pupil with a pen name gets the pen name');
select pg_temp.sign_out();
select is(public.verify_certificate((select value from kept where name = 'code')) ->> 'shown_name', '@pending_check',
  'the public check shows the same @username');

/* ---------- 2. What the teacher's export draws ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(jsonb_array_length(public.class_certificates('clasa-a-viii-a')), 2,
  'allowed: the class''s teacher reads the list for the export');
select is((select jsonb_object_agg(item ->> 'handle', item ->> 'shown_name')
           from jsonb_array_elements(public.class_certificates('clasa-a-viii-a')) as item),
  '{"pending_check": "@pending_check", "adult_writer": "Lia Scrie"}'::jsonb,
  'each row names the pupil by @username, with the name the certificate prints');
select ok((select bool_and(item ? 'id' and item ->> 'class_name' = 'Clasa a VIII-a'
                           and item ->> 'school_name' = 'Școala Gimnazială nr. 5'
                           and item ->> 'teacher_name' is not null and item ? 'signatory_name' and item ? 'crest')
           from jsonb_array_elements(public.class_certificates('clasa-a-viii-a')) as item),
  'with the certificate''s ID, class, school, teacher, signatory and crest for the sheet');
select ok((select bool_and(not (item ? 'printed_name') and not (item ? 'real_name'))
           from jsonb_array_elements(public.class_certificates('clasa-a-viii-a')) as item),
  'and no real name: the teacher types those only into the exported files');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.hint_of($$select public.class_certificates('clasa-a-viii-a')$$), 'space:not_allowed',
  'denied: a pupil can''t read the class''s list');

/* ---------- 3. Nothing left to purge ---------- */

select pg_temp.as_postgres();
select hasnt_function('public', 'certificate_name_deleted_on', 'certificates have no name deletion date');
select hasnt_function('public', 'purge_class_certificate_names', 'and no name purge');
select public.run_retention_jobs();
select is((select count(*)::integer from public.retention_runs where job_name = 'purge_class_certificate_names'
           and ran_at > now() - interval '1 minute'), 0,
  'the nightly run has no certificate names step');

select * from finish();
rollback;
