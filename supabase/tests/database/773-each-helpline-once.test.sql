-- Database tests for "each helpline once" in the help numbers of the apps (S1-E10-46).
-- What it proves:
-- - a youth crisis line with the number of the children's helpline is left out, however it is spaced;
-- - a crisis line with its own number, and two emergency lines with one number, still show;
-- - the rows stay in the table, for staff lists and the ready messages.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

/** How many lines of a kind a visitor gets for a country. */
create function pg_temp.lines_of(country text, wanted text) returns integer language sql as $$
  select count(*)::integer from public.safety_contacts_for(country) where kind::text = wanted $$;

select is_empty(
  $$ select numbers.country, lines.phone_number
     from (values ('RO'), ('AU'), ('CA'), ('NZ')) as numbers (country),
       lateral public.safety_contacts_for(numbers.country) as lines
     where lines.kind in ('child_helpline', 'crisis_youth')
     group by 1, 2 having count(*) > 1 $$,
  'Romania, Australia, Canada and New Zealand list each helpline once');
select results_eq(
  $$ select kind::text, phone_number from public.safety_contacts_for('RO') where phone_number = '116 111' $$,
  $$ values ('child_helpline', '116 111') $$, 'the number stands under the children''s helpline');
select results_eq(
  $$ select phone_number from public.safety_contacts_for('AU') where kind = 'crisis_youth' $$,
  $$ values ('13 11 14') $$, 'a crisis line with its own number still shows');
select is(pg_temp.lines_of('GB', 'crisis_youth'), 2, 'both British crisis lines still show');
select is(pg_temp.lines_of('US', 'emergency'),
  (select count(*)::integer from public.safety_contacts where country_code = 'US' and kind = 'emergency'),
  'two emergency lines with one number both stay, because one is for texting');
select ok(exists (select 1 from public.safety_contacts where country_code = 'RO' and kind = 'crisis_youth'),
  'the row itself stays, for staff lists and ready messages');

-- The same number written with other spaces is still the same number; one without a number stays.
update public.safety_contacts set phone_number = '116-111' where country_code = 'RO' and kind = 'crisis_youth';
select is(pg_temp.lines_of('RO', 'crisis_youth'), 0, 'spaces and dashes make no second number');
update public.safety_contacts set phone_number = null where country_code = 'RO' and kind = 'crisis_youth';
select is(pg_temp.lines_of('RO', 'crisis_youth'), 1, 'a line with only a link still shows');

select * from finish();
rollback;
