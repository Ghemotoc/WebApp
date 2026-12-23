-- Database test for the ready answers of support (story S1-E11-57).
-- What it proves:
-- - the answer about a password names the button on the log-in page, and the one about reports gives
--   the local emergency number before 112, in English and Romanian;
-- - the four new answers are there in both languages, greet the person by name, and hold no other
--   placeholder, so staff can send them as they are;
-- - deleting an account names the forum's "Deleted account".
-- Persona: support (…011), who reads the answers. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-000000000011", "role": "authenticated"}', true);

select ok(
  (select body_en like '%press “Forgot the password?”%' and body_ro like '%apasă „Ai uitat parola?”%'
   from public.support_canned_replies where title = 'Resetting a password'),
  'the password answer names the button on the log-in page');

select ok(
  (select body_en like '%call the local emergency number. In the EU it is 112.'
      and body_ro like '%sună la numărul local de urgență. În UE este 112.'
   from public.support_canned_replies where title = 'Reporting goes through Report'),
  'the reports answer gives the local emergency number first');

create temporary table new_answers on commit drop as
  select * from public.support_canned_replies
  where title in ('A parent’s email did not arrive', 'Free Pro', 'Deleting an account', 'A wrong date of birth');

select is((select count(*)::int from new_answers), 4, 'support has the four new answers');

select ok(
  (select bool_and(replace(body_en, '{{name}}', '') not like '%{{%' and body_en like 'Hi {{name}},%'
      and replace(body_ro, '{{name}}', '') not like '%{{%' and body_ro like 'Bună, {{name}},%')
   from new_answers),
  'each greets the person by name and needs nothing else filled in');

select ok(
  (select body_en like '%under “Deleted account”.' and body_ro like '%sub „Cont șters”.'
   from new_answers where title = 'Deleting an account'),
  'the answer about deleting an account uses the name the forum shows');

select * from finish();
rollback;
