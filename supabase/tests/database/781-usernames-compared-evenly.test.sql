-- Database tests for comparing usernames evenly in every alphabet (story S1-E18-64).
-- What it proves:
-- - a username is taken when another member's name is drawn the same, whichever alphabet its capitals
--   are from, and names that are drawn differently stay free;
-- - staff titles and listed words are found in every reading of a name;
-- - a clear staff title with only digits beside it is refused, an everyday word with a digit isn't;
-- - a title that counts at the edge of a word is refused there, and accepted inside another word;
-- - ordinary names in one alphabet are accepted as before, and names that members have stay.
-- Personas: adult_writer (…01), pending_check (…05), admin (…09). Test data: rolled back.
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
-- Gives the second member a username, past the limit of one change in 30 days.
create function pg_temp.second_member_is(name text) returns void language sql as $$
  update public.profiles set handle = name where id = '00000000-0000-4000-8000-000000000005';
$$;
grant execute on all functions in schema pg_temp to authenticated;

/* ---------- 1. Names that are taken ---------- */

-- Each row: the name a member has, the name somebody types, the answer.
create temp table pairs (has_name text, typed_name text, answer text);
insert into pairs values
  ('Вера', U&'B\0435\0440\0430', 'taken'),
  ('вера', U&'B\0435\0440\0430', 'taken'),
  ('Вера', 'вера', 'taken'),
  ('Никита', U&'H\0438\043A\0438\0442\0430', 'taken'),
  ('Нина', U&'H\0438\043D\0430', 'taken'),
  ('Ηλίας', U&'H\03BB\03AF\03B1\03C2', 'taken'),
  ('Νίκος', U&'N\03AF\03BA\03BF\03C2', 'taken'),
  ('bob_k', U&'\0412ob_k', 'taken'),
  ('ВОВА', 'BOBA', 'taken'),
  ('ΑΝΝΑ', 'ANNA', 'taken'),
  ('Вова', 'BOBA', 'ok'),
  ('Άννα', 'Anna', 'ok'),
  ('Άννα', 'ANNA', 'ok'),
  ('Вера', 'Вероника', 'ok'),
  ('Анна', 'Anna', 'ok');
grant select on pairs to authenticated;

create function pg_temp.answer_for(has_name text, typed_name text) returns text language plpgsql as $$
declare
  outcome text;
begin
  perform pg_temp.as_postgres();
  perform pg_temp.second_member_is(has_name);
  perform pg_temp.sign_in('01');
  outcome := public.check_handle(typed_name);
  perform pg_temp.as_postgres();
  return outcome;
end;
$$;
select is(pg_temp.answer_for(has_name, typed_name), answer, has_name || ' and ' || typed_name || ': ' || answer) from pairs;

-- The member's own name is theirs, in any capitals.
select pg_temp.second_member_is('Вера');
select pg_temp.sign_in('05');
select is(public.check_handle('ВЕРА'), 'ok', 'a member may write the own name in capitals');
select pg_temp.as_postgres();
select is(public.handle_is_taken('ВЕРА', '00000000-0000-4000-8000-000000000005'), false, 'the account left out does not count');
select is(public.handle_is_taken('ВЕРА', null), true, 'without an account left out it counts');

/* ---------- 2. Staff titles and listed words ---------- */

select pg_temp.sign_in('01');
select is(public.check_handle(name), 'looks_like_staff', name || ' is refused')
from unnest(array[U&'\0430\0434M\0438\043D', U&'M\043E\0434\0435\0440\0430\0442\043E\0440', U&'\041Cod',
  U&'\0422eam', U&'\03A5\03C0\03BF\03C3T\03AE\03C1\03B9\03BE\03B7', 'админ', 'Модератор']) as names (name);
select is(public.check_handle(name), 'looks_like_staff', name || ' is refused')
from unnest(array['admin1', 'Admin2026', 'support24', '24support', 'suport1', 'staff1', 'mod7', 'mods3', '1mod1', 'lia_mod7',
  'админ1', 'поддержка24', 'مشرف1', 'एडमिन२', 'soporte9']) as names (name);
select is(public.check_handle(name), 'ok', name || ' is accepted')
from unnest(array['team7', 'editor99', 'owner1', 'safety1', 'trust5', 'system32', 'root7', 'legal1', 'modern1', 'model3',
  'staffan1', 'lia7', '7lia', 'Вера3', 'Маша2010', 'Νίκος7', 'Иван_Петров', 'Ελένη_Κ', 'Борис', 'محمد1', 'राम२', '12345']) as names (name);
select is(public.check_handle(name), 'looks_like_staff', name || ' is refused')
from unnest(array['版主', '小说版主', '版主小李', '小说版主7', 'lia版主', '小说_版主']) as names (name);
select is(public.check_pen_name('小说版主 王伟'), 'looks_like_staff', 'each word of a pen name is looked at');
select is(public.check_handle(name), 'ok', name || ' is accepted')
from unnest(array['出版主编', '出版主任', '时间管理', '出版社']) as names (name);
select is(public.check_pen_name(U&'\0410\0434M\0438\043D 7'), 'looks_like_staff', 'a pen name gets the same check');
select pg_temp.as_postgres();
select is(public.name_has_listed_word(U&'SHI\0422lord'), true, 'a listed word is found in every reading');

/* ---------- 3. Names that members already have ---------- */

select pg_temp.second_member_is('support24');
select is((select handle from public.profiles where id = '00000000-0000-4000-8000-000000000005'), 'support24',
  'a name that a member already has stays');
select pg_temp.sign_in('09');
select is((select name from public.admin_names_like_staff()), 'support24', 'staff see it in their list');
select pg_temp.sign_in('01');
select throws_ok($$select * from public.admin_names_like_staff()$$, '42501', null, 'a member sees no list');

/* ---------- 4. Inner functions are closed ---------- */

select throws_ok($$select public.username_readings('a')$$, '42501', null, 'a member can not call username_readings');
select throws_ok($$select public.latin_capitals('a')$$, '42501', null, 'a member can not call latin_capitals');
select throws_ok($$select public.handle_is_taken('a', null)$$, '42501', null, 'a member can not call handle_is_taken');
select throws_ok($$select public.reserved_reason_of_name('a')$$, '42501', null, 'a member can not call reserved_reason_of_name');
select throws_ok($$select public.words_without_edge_digits('a')$$, '42501', null, 'a member can not call words_without_edge_digits');

select * from finish();
rollback;
