-- Database tests for usernames in more alphabets (story S1-E18-48).
-- What it proves:
-- - two characters are enough in Chinese, Japanese and Korean, and nowhere else;
-- - the joining sign is accepted inside a word that needs it, and refused anywhere else;
-- - two names that differ only by that sign count as the same name, and both open the profile;
-- - the table itself refuses a name that is too short, and the staff titles are refused.
-- Persona: adult_writer (…01). Test data: rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select no_plan();

set local role authenticated;
set local request.jwt.claims to '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

/* ---------- 1. Length ---------- */

select is(public.check_handle(name), 'ok', name || ' is a whole name')
from unnest(array['作者', '王伟', '佐々', 'さき', 'ミー', '민준', '가나다', '𠮷田']) as names (name);
select is(public.check_handle(name), 'too_short', name || ' is too short')
from unnest(array['王', 'あ', '민', 'ab', 'a王', '王1', 'Ян', 'नव', '👩👩', 'ㄱㄴ', '王 ', '··']) as names (name);

/* ---------- 2. The joining sign ---------- */

-- In this section ‹ stands for U+200C and › for U+200D, so the signs can be seen.
create function pg_temp.with_signs(name text) returns text language sql as $$
  select translate(name, '‹›', U&'\200C\200D');
$$;
select is(public.check_handle(pg_temp.with_signs(name)), 'ok', name || ' needs the sign')
from unnest(array['می‹نویسم', 'کتاب‹خانه', 'क्‹षमा', 'क्›षमा', 'র›্যাব']) as names (name);
select is(public.check_handle(pg_temp.with_signs(name)), 'invisible_characters', name || ' hides the sign')
from unnest(array['lia‹writes', 'lia›writes', 'Мари‹я', '‹کتاب', 'کتاب‹', 'کت‹‹اب', 'کت›اب', 'क‹मल', 'कमल‹', '王‹伟伟',
  'کتاب‹lia', 'শ্র›ী']) as names (name);
select is(public.check_pen_name(pg_temp.with_signs('کتاب‹خانه ما')), 'ok', 'a pen name takes it too');
select is(public.check_pen_name(pg_temp.with_signs('Lia‹ Scrie')), 'invisible_characters', 'and refuses it between other letters');

/* ---------- 3. The same name with and without the sign ---------- */

reset role;
update public.profiles set handle = pg_temp.with_signs('کتاب‹خانه') where id = '00000000-0000-4000-8000-000000000002';
select is((select handle_skeleton from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  public.username_skeleton('کتابخانه'), 'the look-alike form leaves the sign out');
select is((select count(*)::integer from public.profile_for_handle('کتابخانه')), 1, 'the address without the sign opens the profile');
select is((select count(*)::integer from public.profile_for_handle(pg_temp.with_signs('کتاب‹خانه'))), 1, 'and the one with it');
set local role authenticated;
select is(public.check_handle('کتابخانه'), 'taken', 'nobody else can take the name without the sign');

/* ---------- 4. The table and the staff titles ---------- */

reset role;
select throws_ok($$update public.profiles set handle = 'ab' where id = '00000000-0000-4000-8000-000000000001'$$, '23514', null,
  'the table refuses two Latin letters');
select lives_ok($$update public.profiles set handle = '作者' where id = '00000000-0000-4000-8000-000000000001'$$,
  'and takes two Chinese ones');
set local role authenticated;
select is(public.check_handle(name), 'looks_like_staff', name || ' imitates staff')
from unnest(array['官方', '管理员', '客服', '公式', '運営', '관리자', '운영자', '官方_lia']) as names (name);
select is(public.check_handle('图书管理学'), 'ok', 'a title inside a longer word is fine');

select * from finish();
rollback;
