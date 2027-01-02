-- Database tests for the number of link picture files that wait to be deleted (S1-E10-45; Nora,
-- SAFETY, 1 Jan 2027). What it proves:
-- - safeguarding staff get the number of files that have waited for more than 30 minutes, and 0
--   while no file has waited that long;
-- - staff without the permission, members and visitors are refused.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- A fresh password sign-in, as Supabase's tokens carry it in "amr".
create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
                                                     'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

delete from public.link_card_files_to_delete;
insert into public.link_card_files_to_delete (file_name, created_at) values
  ('00000000-0000-4000-8000-00000000a001.png', now() - interval '5 minutes'),
  ('00000000-0000-4000-8000-00000000a002.png', now() - interval '30 minutes');

select pg_temp.sign_in('10');
select is(public.admin_waiting_link_pictures(), 0, 'a file that has waited for 30 minutes or less does not count');

reset role;
update public.link_card_files_to_delete set created_at = now() - interval '31 minutes'
where file_name = '00000000-0000-4000-8000-00000000a002.png';
select pg_temp.sign_in('10');
select is(public.admin_waiting_link_pictures(), 1, 'a moderator with the safeguarding permission sees the file that waits too long');
select pg_temp.sign_in('08');
select is(public.admin_waiting_link_pictures(), 1, 'an owner with the safeguarding permission sees the same number');

select pg_temp.sign_in('09');
select throws_ok('select public.admin_waiting_link_pictures()', '42501', null,
  'an admin without the safeguarding permission is refused');
select pg_temp.sign_in('11');
select throws_ok('select public.admin_waiting_link_pictures()', '42501', null, 'support staff are refused');
select pg_temp.sign_in('01');
select throws_ok('select public.admin_waiting_link_pictures()', '42501', null, 'a member is refused');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role":"anon"}', true);
select throws_ok('select public.admin_waiting_link_pictures()', '42501', null, 'a visitor is refused');

reset role;
delete from public.link_card_files_to_delete;
select pg_temp.sign_in('10');
select is(public.admin_waiting_link_pictures(), 0, 'the number goes back to 0 once the files are gone');

reset role;
select * from finish();
rollback;
