-- Database tests for staff titles in every alphabet (story S1-E18-62).
-- What it proves:
-- - a clear staff title is refused anywhere in a name in Chinese, Japanese, Korean and Thai;
-- - a short word with other meanings is fine inside a longer word;
-- - the same titles are refused in the other alphabets and in the interface languages;
-- - ordinary names in the same alphabets are accepted;
-- - a name that a member already has stays, and only staff see it in a list, until they approve it.
-- Personas: adult_writer (…01), pending_check (…05), admin (…09), moderator (…10). Test data: rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select no_plan();

create function pg_temp.sign_in(persona_suffix text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona_suffix, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
grant execute on all functions in schema pg_temp to authenticated;

/* ---------- 1. Words without spaces between them ---------- */

select pg_temp.sign_in('01');
select is(public.check_handle(name), 'looks_like_staff', name || ' is refused')
from unnest(array['官方客服', '管理员1', '小王管理员', '官方王伟', '公式サポート', '運営チーム', 'サポート係', '운영팀',
  '김관리자', '고객센터24', 'แอดมินเว็บ', '公式1', 'lia公式', '管理lia',
  '网站工作人员', '工作人員小王', '版主']) as names (name);
select is(public.check_handle(name), 'ok', name || ' is accepted')
from unnest(array['图书管理学', '管理学', '数学公式集', '出版主编', '王伟', 'さくら', 'サポーター', '김민준', 'สมชาย']) as names (name);

/* ---------- 2. The other alphabets ---------- */

select is(public.check_handle(name), 'looks_like_staff', name || ' is refused')
from unnest(array['модератор', 'Модератор_Иван', 'главныймодератор', 'админ', 'адміністратор', 'διαχειριστής',
  'المشرف', 'مشرف_القصص', 'مدير_الموقع', 'پشتیبانی', 'מנהל_האתר', 'मॉडरेटर', 'मॉडरेटर_राम', 'প্রশাসক', 'moderador', 'administrateur',
  'amministratore', 'kundtjänst', 'soporte']) as names (name);
select is(public.check_pen_name(name), 'looks_like_staff', name || ' is refused as a pen name')
from unnest(array['Иван Модератор', 'فريق الدعم', 'राम प्रशासक', '官方 小王']) as names (name);
select is(public.check_handle(name), 'ok', name || ' is accepted')
from unnest(array['Иван_Петров', 'Ελένη_Κ', 'محمد_علي', 'مدثر', 'משה_כהן', 'राम_शर्मा', 'প্রিয়া_দাস', 'modesto']) as names (name);

/* ---------- 3. Names that members already have ---------- */

select pg_temp.as_postgres();
select is((select count(*)::integer from public.profiles where id = '00000000-0000-4000-8000-000000000005'), 1, 'the member is there');
update public.profiles set handle = '管理员小李', pen_name = 'Иван Модератор' where id = '00000000-0000-4000-8000-000000000005';
select pg_temp.sign_in('01');
select throws_ok('select * from public.admin_names_like_staff()', '42501', null, 'denied: a member can''t read the list');
select pg_temp.sign_in('09');
select results_eq('select user_id, name_kind, name from public.admin_names_like_staff() order by name_kind',
  $$values ('00000000-0000-4000-8000-000000000005'::uuid, 'handle', '管理员小李'),
           ('00000000-0000-4000-8000-000000000005'::uuid, 'pen_name', 'Иван Модератор')$$,
  'allowed: an admin sees both names, and no name of a staff account');
select pg_temp.as_postgres();
select is((select handle from public.profiles where id = '00000000-0000-4000-8000-000000000005'), '管理员小李', 'the member keeps the name');
select pg_temp.sign_in('10');
select public.admin_approve_username('00000000-0000-4000-8000-000000000005', 'handle', '管理员小李', 'A test reason.');
select pg_temp.sign_in('09');
select is((select string_agg(name_kind, ',') from public.admin_names_like_staff()), 'pen_name', 'an approved name leaves the list');
select pg_temp.as_postgres();
update public.profiles set deleted_at = now() where id = '00000000-0000-4000-8000-000000000005';
select pg_temp.sign_in('09');
select is((select count(*)::integer from public.admin_names_like_staff()), 0, 'and so does a deleted account');

select * from finish();
rollback;
