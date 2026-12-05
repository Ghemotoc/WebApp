-- Database tests for "Contests and results" (NEWLOOK-3c, board A03; migration
-- newlook_contests_and_results; CLAUDE.md rules 1 and 14).
-- What it proves:
-- - staff save a contest's sponsor in the editor; one over 80 characters is refused; the hub's
--   open contests carry it, with their audience;
-- - contests_with_results() lists a contest only once its results are published, to visitors too,
--   with its entries, its winner's pen name and its sponsor, and drops it when its landing page
--   is archived;
-- - my_class_contests() shows a running class competition to its teacher and its pupils only,
--   not once its results are published, and not to a visitor.
-- Personas: admin (…09), adult_writer (…01, Romania), teacher (…07), teen_17 (…02).
-- Test data: one contest on a contest landing page and one class with a competition; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(15);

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
grant execute on all functions in schema pg_temp to anon, authenticated;

create temporary table kept (label text primary key, id uuid, code text) on commit drop;
grant all on kept to anon, authenticated;

-- Other tests on the same database may have used up the personas' hourly limits; rolled back.
delete from public.rate_limit_events
where user_id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007');

/* ---------- 1. A contest with a sponsor ---------- */

-- An admin sets up a complete contest for adults in Romania, open since yesterday (as in 317).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
insert into kept (label, id) values ('page', public.admin_create_landing_page('rezultate-concurs', 'contest'));
insert into kept (label, id) values ('contest', public.admin_create_contest('rezultate-concurs'));
select public.admin_publish_cms_version(public.admin_save_cms_draft('help_page', 'regulament-rezultate', 'RO', language_code,
  jsonb_build_object('title', 'Rules', 'section', 'Contests', 'body', 'The rules.', 'isLegal', false),
  public.romania_today()))
from (values ('ro'), ('en')) as languages (language_code);
select public.admin_publish_landing_page(public.admin_save_landing_page_draft((select id from kept where label = 'page'),
  jsonb_build_object('theme', 'gold', 'blocks', jsonb_build_array(
    '{"id": "h", "kind": "hero", "ro": {"title": "Concursul", "intro": ""}, "en": {"title": "The contest", "intro": ""}}'::jsonb,
    jsonb_build_object('id', 'd', 'kind', 'key_dates', 'ro', '{"heading": "Date", "note": ""}'::jsonb,
      'en', '{"heading": "Dates", "note": ""}'::jsonb, 'dates', jsonb_build_object(
        'entries_open', public.romania_today() - 1, 'entries_close', public.romania_today() + 10,
        'results', public.romania_today() + 20)),
    '{"id": "r", "kind": "rules", "ro": {"heading": "Regulament", "body": "", "link_label": "Citește regulamentul"},
      "en": {"heading": "Rules", "body": "", "link_label": "Read the rules"}, "link": "/help/regulament-rezultate"}'::jsonb)),
  public.romania_today(), null));
select public.admin_save_contest((select id from kept where label = 'contest'), jsonb_build_object(
  'name_ro', 'Concursul de iarnă', 'name_en', 'The winter contest',
  'entries_open_on', public.romania_today() - 1, 'entries_close_on', public.romania_today() + 10,
  'results_on', public.romania_today() + 20,
  'age_groups', '["18_plus"]'::jsonb, 'market_codes', '["RO"]'::jsonb, 'language_codes', '["ro"]'::jsonb,
  'what_counts_ro', 'O povestire', 'what_counts_en', 'A short story', 'word_limit', 5000,
  'prize_ro', 'O carte', 'prize_en', 'A book', 'prize_delivered_by', 'The organiser',
  'judges', 'The editorial team', 'rules_page_key', 'regulament-rezultate', 'sponsor_name', '  Libris  '));
select public.admin_open_contest((select id from kept where label = 'contest'));

select is((select sponsor_name from public.contests where id = (select id from kept where label = 'contest')),
  'Libris', 'staff save the sponsor, trimmed');
select throws_ok(
  format($$ select public.admin_save_contest(%L, jsonb_build_object('sponsor_name', repeat('a', 81))) $$,
         (select id from kept where label = 'contest')),
  '23514', null, 'a sponsor over 80 characters is refused');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select sponsor_name from public.writers_hub_contests() where page_slug = 'rezultate-concurs'), 'Libris',
  'the hub''s open contest names its sponsor');
select is((select audience::text from public.writers_hub_contests() where page_slug = 'rezultate-concurs'), '18_plus',
  'and its audience: a contest for adults only is 18+');

/* ---------- 2. Published results ---------- */

select pg_temp.sign_out();
select is((select count(*) from public.contests_with_results() where page_slug = 'rezultate-concurs'), 0::bigint,
  'a contest without published results isn''t listed');

-- The writer's entry wins and staff publish the results.
select pg_temp.as_postgres();
insert into public.contest_entries (user_id, contest_id, story_id, award)
values ('00000000-0000-4000-8000-000000000001', (select id from kept where label = 'contest'),
        '00000000-0000-4000-9000-000000000001', 'winner');
update public.contests set results_published_at = now() where id = (select id from kept where label = 'contest');
insert into kept (label, code)
select 'winner', public.display_name(handle, pen_name) from public.profiles where id = '00000000-0000-4000-8000-000000000001';

select pg_temp.sign_out();
select results_eq(
  $$ select name_en, entry_count, sponsor_name from public.contests_with_results() where page_slug = 'rezultate-concurs' $$,
  $$ values ('The winter contest', 1, 'Libris') $$,
  'a visitor sees the finished contest with its entries and its sponsor');
select is((select winner_name from public.contests_with_results() where page_slug = 'rezultate-concurs'),
  (select code from kept where label = 'winner'),
  'with the winner by pen name, as the landing page names them');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is((select count(*) from public.contests_with_results() where page_slug = 'rezultate-concurs'), 1::bigint,
  'a signed-in member sees it too');

select pg_temp.as_postgres();
update public.landing_pages set archived_at = now() where id = (select id from kept where label = 'page');
select pg_temp.sign_out();
select is((select count(*) from public.contests_with_results() where page_slug = 'rezultate-concurs'), 0::bigint,
  'a contest whose landing page is archived leaves the list');

/* ---------- 3. Class contests ---------- */

-- The teacher runs a class with one pupil and a competition that is running now.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.create_class_space('Clasa 9B rezultate', 'Atelier.', '', 'plum', 9, 'Liceul Teoretic Nr. 1');
insert into kept (label, code) select 'invite', public.make_class_invite('clasa-9b-rezultate', 30, 10) ->> 'code';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.join_class_space((select code from kept where label = 'invite'));
select pg_temp.as_postgres();
insert into public.class_competitions (user_id, space_id, name, starts_on, ends_on, starts_at, ends_at)
select '00000000-0000-4000-8000-000000000007', id, 'Orașul meu în 2050', current_date - 1, current_date + 6,
  now() - interval '1 day', now() + interval '6 days'
from public.spaces where slug = 'clasa-9b-rezultate';

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select results_eq(
  $$ select space_slug, class_name, contest_name from public.my_class_contests() where space_slug = 'clasa-9b-rezultate' $$,
  $$ values ('clasa-9b-rezultate', 'Clasa 9B rezultate', 'Orașul meu în 2050') $$,
  'a pupil sees the competition running in the class');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is((select count(*) from public.my_class_contests() where space_slug = 'clasa-9b-rezultate'), 1::bigint,
  'so does the teacher');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is((select count(*) from public.my_class_contests() where space_slug = 'clasa-9b-rezultate'), 0::bigint,
  'someone outside the class doesn''t');

select pg_temp.as_postgres();
update public.class_competitions set ended_at = now(), published_at = now() where name = 'Orașul meu în 2050';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*) from public.my_class_contests() where space_slug = 'clasa-9b-rezultate'), 0::bigint,
  'a competition whose results are published is no longer running');

select pg_temp.sign_out();
select throws_ok($$ select * from public.my_class_contests() $$, '42501', null,
  'a visitor can''t ask for class contests');
select pg_temp.as_postgres();
select ok(has_function_privilege('anon', 'public.contests_with_results()', 'execute'),
  'visitors may read published results');

select * from finish();
rollback;
