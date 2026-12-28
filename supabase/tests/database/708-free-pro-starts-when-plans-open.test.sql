-- Database tests for free Pro that starts on the day plans open (story S1-E2-33; Robert, 28 Dec
-- 2026: "From the day plans open."; "Yes, start both when plans open").
-- What it proves:
-- - plans are not open, and staff can't open them from the settings page;
-- - until plans open, a member with free Pro has it, with no end date, whatever date was kept at
--   sign-up, and a member without it has none;
-- - once plans open, the 12 and the 24 months count from that day; a member who joins later counts
--   from the day of joining; no end is ever earlier than the one kept at sign-up; and free Pro ends;
-- - the helpers are internal: a signed-in member can't call them;
-- - the public words in ten languages say that the months start when plans open, and the versions
--   from 1 February 2027 no longer name the offer;
-- - Terms 1.2 is there in ten languages, is not an important change and says the same.
-- Who runs it: npx supabase test db. Personas: adult_writer and the admin. The words are read from the
-- tables, not from today's page, so the test says the same on any later day.
begin;

create extension if not exists pgtap with schema extensions;

select plan(25);

create function pg_temp.sign_in(user_id uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;

-- Sets the day plans open the way a release does.
create function pg_temp.open_plans(opens_at timestamptz) returns void language sql as $$
  update public.settings set value = to_jsonb(opens_at) where key = 'plans_open_at';
$$;

-- Gives the adult writer free Pro the way grant_sign_up_pro() keeps it for someone who joined then.
create function pg_temp.joined(joined_at timestamptz, reason text, months integer) returns void
language sql as $$
  update public.profiles set pro_until = joined_at + make_interval(months => months), pro_reason = reason
  where id = '00000000-0000-4000-8000-000000000001';
$$;

-- The end my_premium() gives the signed-in member.
create function pg_temp.shown_end() returns timestamptz language sql as $$
  select (public.my_premium() ->> 'proUntil')::timestamptz;
$$;

/* ---------- 1. Plans are not open ---------- */

select is((select value from public.settings where key = 'plans_open_at'), 'null'::jsonb,
  'no opening day is set');
select is((select is_public from public.settings where key = 'plans_open_at'), false,
  'and the setting is not public');
select is(public.plans_open_since(), null, 'so plans are not open');
select is(public.setting_value_problem('null'::jsonb, '"2027-06-01T00:00:00+03:00"'::jsonb), 'wrong_kind',
  'staff can''t fill the day from the settings page: only a release opens plans');

update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');

select pg_temp.joined(now() - interval '1 month', 'early_member', 12);
select ok(public.has_pro(), 'an early member has free Pro before plans open');
select is(public.my_premium() ->> 'proReason', 'early_member', 'my_premium() says why');
select is(public.my_premium() -> 'proUntil', 'null'::jsonb, 'and gives no end date');
select pg_temp.joined(now() - interval '3 years', 'early_member', 12);
select ok(public.has_pro(), 'free Pro never ends before plans open, even after the date kept at sign-up');

-- A day that is set but still ahead changes nothing yet.
select pg_temp.open_plans(now() + interval '1 week');
select is(pg_temp.shown_end(), null, 'a day that is still ahead shows no end date either');

update public.profiles set pro_until = null, pro_reason = null
where id = '00000000-0000-4000-8000-000000000001';
select ok(not public.has_pro(), 'a member who earned no free Pro has none');

/* ---------- 2. Plans are open ---------- */

select pg_temp.open_plans(now() - interval '2 months');
select pg_temp.joined(now() - interval '10 months', 'early_member', 12);
select is(pg_temp.shown_end(), now() - interval '2 months' + interval '12 months',
  'the 12 months count from the day plans opened');
select pg_temp.joined(now() - interval '10 months', 'invite_link', 24);
select is(pg_temp.shown_end(), now() - interval '2 months' + interval '24 months',
  'and so do the 24 months of an invitation');
select pg_temp.joined(now() - interval '1 day', 'invite_link', 24);
select is(pg_temp.shown_end(), now() - interval '1 day' + interval '24 months',
  'a person who joins through an invitation after that day counts from the day of joining');
select ok(
  (select bool_and(public.free_pro_end(kept_end, reason) >= kept_end)
   from (values (now() + interval '1 year', 'early_member'), (now() + interval '30 months', 'early_member'),
     (now() - interval '1 year', 'invite_link'), (now() + interval '3 years', 'invite_link')) as kept (kept_end, reason)),
  'no end is ever earlier than the one kept at sign-up');

select pg_temp.open_plans(now() - interval '13 months');
select pg_temp.joined(now() - interval '14 months', 'early_member', 12);
select ok(not public.has_pro(), 'free Pro ends 12 months after plans opened');
select is(public.my_premium() -> 'proReason', 'null'::jsonb, 'and my_premium() then names no reason');
select ok(not public.can_use_premium('atlas_series'), 'so premium features close for that member');

/* ---------- 3. Who may call the helpers ---------- */

set local role authenticated;
select throws_ok($$ select public.plans_open_since() $$, '42501', null,
  'denied: a member can''t call plans_open_since()');
select throws_ok($$ select public.free_pro_end(now(), 'early_member') $$, '42501', null,
  'denied: a member can''t call free_pro_end()');
reset role;

/* ---------- 4. The words, in ten languages ---------- */

-- The words for "once plans open" in each language.
create temporary table opening_words (language_code text, words text) on commit drop;
insert into opening_words values
  ('en', 'plans open'), ('ro', 'deschiderea planurilor'), ('sv', 'när abonnemangen öppnar'),
  ('nb', 'når abonnementene åpner'), ('da', 'når abonnementerne åbner'), ('de', 'sobald die Tarife starten'),
  ('fr', 'l’ouverture des formules'), ('es', 'cuando abran los planes'), ('it', 'apertura dei piani'),
  ('pt', 'abertura dos planos');

select is(
  (select count(*)::integer from public.join_prompt_promotions as lines
   join opening_words using (language_code) where strpos(lines.words, opening_words.words) > 0),
  20, 'both offer lines say it in ten languages');
select is(
  (select count(distinct (versions.entry_key, versions.language_code))::integer
   from public.cms_versions as versions join opening_words using (language_code)
   where versions.entry_key in ('is-it-free', 'plans-and-free-pro')
     and strpos(versions.content::text, opening_words.words) > 0),
  20, '"Is it free?" and the Help page about plans say it in ten languages');
select is(
  (select count(*)::integer from opening_words where exists (
     select 1 from public.landing_page_versions as versions
     join public.landing_pages as pages on pages.id = versions.page_id
     where pages.slug = 'plans'
       and strpos(versions.content #>> array['blocks', '0', language_code, 'intro'], opening_words.words) > 0
       and strpos(versions.content #>> array['blocks', '4', language_code, 'items', '1', 'answer'], opening_words.words) > 0)),
  10, 'the plans page says it under the title and in the answer about paid plans');

-- From 1 February 2027 the newest version of each page no longer names the offer.
select is(
  (select count(*)::integer from (
     select distinct on (language_code) content ->> 'answer' as answer from public.cms_versions
     where entry_key = 'is-it-free' and show_from = date '2027-02-01'
     order by language_code, published_at desc) as later
   where later.answer !~ '(12|2027)'),
  10, 'from 1 February 2027 "Is it free?" names no offer, in ten languages');
select is(
  (select count(*)::integer from opening_words
   cross join lateral (
     select versions.content from public.landing_page_versions as versions
     join public.landing_pages as pages on pages.id = versions.page_id
     where pages.slug = 'plans' and versions.show_from = date '2027-02-01'
     order by versions.published_at desc limit 1) as later
   where later.content #>> array['blocks', '0', language_code, 'intro'] ~ '(12|2027)'
     or later.content #>> array['blocks', '4', language_code, 'items', '1', 'answer'] ~ '(12|2027)'),
  0, 'and neither does the plans page');

/* ---------- 5. Terms 1.2 ---------- */

select is(
  (select count(*)::integer from public.legal_document_versions as versions
   join public.legal_documents as documents on documents.id = versions.document_id
   join opening_words on opening_words.language_code = versions.language
   where documents.slug = 'terms' and versions.version_label = '1.2' and not versions.is_material),
  10, 'Terms 1.2 is there in ten languages, and nobody accepts anything again');

select * from finish();
rollback;
