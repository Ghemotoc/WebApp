-- Database tests for the support contacts on a safeguarding case (story S1-E10-25; Nora, SAFETY,
-- night check of 23 Dec 2026, story D).
-- What it proves:
-- - a country with contacts shows its own;
-- - a country without any, a country with only a hotline for sexual images of children, and an
--   account without a country get the two international directories, never Romania's numbers;
-- - the gap is counted only when the country is known;
-- - staff without the safeguarding permission, members and visitors get nothing.
begin;

create extension if not exists pgtap with schema extensions;

select plan(15);

create temp table ids as select
  '00000000-0000-4000-8000-000000000001'::uuid as adult_writer,
  '00000000-0000-4000-8000-000000000009'::uuid as admin,
  '00000000-0000-4000-8000-000000000010'::uuid as moderator,
  '00000000-0000-4000-8000-000000000015'::uuid as blocker;
grant select on ids to authenticated, anon;

create function pg_temp.sign_in_as(user_id uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;

-- One open safeguarding case about blocker, and a made-up country (QA) with only a hotline.
create temp table child_case as
  with made as (
    insert into public.cases (reference, source, user_id, item_type, item_id, tier, deadline_at, is_safeguarding)
    select 'M-TEST-611', 'report', blocker, 'profile', gen_random_uuid(), 'same_day', now() + interval '1 day', true from ids
    returning id)
  select id from made;
grant select on child_case to authenticated, anon;
delete from public.safety_contacts where country_code = 'QA';
insert into public.safety_contacts (country_code, kind, position, label, link, confidence, last_checked_on)
values ('QA', 'csam_hotline', 1, 'Only a hotline', 'https://example.org', 'High', current_date);
delete from public.safety_contact_gaps where country_code in ('IS', 'QA');

-- What the case page gets when blocker lives in a country (null: no country).
create function pg_temp.contacts_for(country text) returns jsonb language plpgsql as $$
declare
  answer jsonb;
begin
  reset role;
  update public.profiles set country_code = country where id = (select blocker from ids);
  perform pg_temp.sign_in_as((select moderator from ids));
  set local role authenticated;
  answer := public.admin_case_support_contacts((select id from child_case));
  reset role;
  return answer;
end;
$$;

create temp table answers as
  select name, pg_temp.contacts_for(country) as answer
  from (values ('romania', 'RO'), ('ireland', 'IE'), ('iceland', 'IS'), ('hotline only', 'QA'), ('none', null)) as wanted (name, country);

-- The labels of the two international directories, and of Romania's contacts.
create temp table directory_labels as
  select jsonb_agg(label order by kind, position) as labels from public.safety_contacts where country_code = 'ZZ';
create function pg_temp.labels_of(wanted_name text) returns jsonb language sql as $$
  select jsonb_agg(contact -> 'label') from answers, jsonb_array_elements(answer -> 'contacts') as contact where name = wanted_name;
$$;

/* ---------- 1. A country with contacts shows its own ---------- */

select is((select answer ->> 'is_fallback' from answers where name = 'romania'), 'false', 'Romania shows its own contacts');
select ok((select answer -> 'contacts' @> '[{"phone_number": "112"}]' from answers where name = 'romania'), 'with 112');
select is((select answer ->> 'country_code' from answers where name = 'ireland'), 'IE', 'Ireland shows its own contacts');

/* ---------- 2. No contacts, or no country: the international directories ---------- */

select is((select answer ->> 'is_fallback' from answers where name = 'iceland'), 'true', 'a country without contacts gets the fallback');
select is((select answer ->> 'country_code' from answers where name = 'iceland'), 'IS', 'and keeps its own name');
select is(pg_temp.labels_of('iceland'), (select labels from directory_labels), 'which is the two international directories');
select ok(not (select answer -> 'contacts' @> '[{"phone_number": "112"}]' from answers where name = 'iceland'), 'never Romania''s 112');
select is(pg_temp.labels_of('hotline only'), (select labels from directory_labels),
  'a country with only a hotline for sexual images gets the directories too');
select is(pg_temp.labels_of('none'), (select labels from directory_labels), 'and so does an account without a country');
select is((select answer -> 'country_code' from answers where name = 'none'), 'null'::jsonb, 'whose country stays unknown');

/* ---------- 3. The gap is counted when the country is known ---------- */

select is((select sum(times_seen)::integer from public.safety_contact_gaps where country_code in ('IS', 'QA')), 2,
  'both countries without contacts are counted once');
select is((select count(*)::integer from public.safety_contact_gaps where country_code = 'ZZ'), 0, 'the unknown country is not');

/* ---------- 4. Who may ask ---------- */

set local role authenticated;
select pg_temp.sign_in_as((select admin from ids));
select throws_ok($$ select public.admin_case_support_contacts((select id from child_case)) $$, '42501', null,
  'an admin without the safeguarding permission can''t');
select pg_temp.sign_in_as((select adult_writer from ids));
select throws_ok($$ select public.admin_case_support_contacts((select id from child_case)) $$, '42501', null, 'a member can''t');
set local role anon;
select throws_ok($$ select public.admin_case_support_contacts((select id from child_case)) $$, '42501', null, 'a visitor can''t');

select * from finish();
rollback;
