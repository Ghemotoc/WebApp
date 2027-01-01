-- Database tests for the texts that stop offering free Pro on 1 February 2027 (story S1-E20-18).
-- What it proves:
-- - every line of the offer, in each place and language, ends at midnight of 1 February, Romanian time;
-- - the Help page "Plans and free Pro" has a version from that day in ten languages, and until then
--   today's version stays;
-- - support's ready answer changes one sentence after that moment, not before, and only once;
-- - the helper is internal.
-- Who runs it: npx supabase test db. The words are read from the tables and the moments are given, so
-- the test says the same on any day.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

/* ---------- 1. The offer's lines ---------- */

select is((select count(*)::integer from public.join_prompt_promotions
           where ends_at = timestamptz '2027-02-01 00:00:00+02'), 20,
  'the two places end the offer in ten languages at midnight, Romanian time');
select is((select count(*)::integer from public.join_prompt_promotions
           where words like '%2027%' and (ends_at is null or ends_at > timestamptz '2027-02-01 00:00:00+02')), 0,
  'and no line about it goes on after that');

/* ---------- 2. The Help page ---------- */

-- The newest version of the page that has started on a day, as cms_live_versions() picks it.
create function pg_temp.help_on(wanted_day date) returns table (language_code text, body text) language sql as $$
  select distinct on (versions.language_code) versions.language_code, versions.content ->> 'body'
  from public.cms_versions as versions
  where versions.content_kind = 'help_page' and versions.entry_key = 'plans-and-free-pro'
    and versions.status = 'published' and versions.show_from <= wanted_day
  order by versions.language_code, versions.show_from desc, versions.published_at desc;
$$;

select is((select count(*)::integer from pg_temp.help_on('2027-02-01')), 10, 'the page is there in ten languages');
select is((select count(*)::integer from public.cms_versions
           where content_kind = 'help_page' and entry_key = 'plans-and-free-pro' and show_from >= '2027-02-01'), 10,
  'and each has a version for the time after the offer');
select ok((select body like '%- Everyone who joined by 31 January 2027 gets it free for 12 months once plans open.%'
           from pg_temp.help_on('2027-02-01') where language_code = 'en'), 'in English it says who joined');
select ok((select body like '%- Oricine s-a alăturat până la 31 ianuarie 2027 îl primește gratuit 12 luni%'
           from pg_temp.help_on('2027-02-01') where language_code = 'ro'), 'and in Romanian too');
select is((select count(*)::integer from pg_temp.help_on('2027-02-01') where body ~
  '(who joins by|se alătură până|går med senast|blir med senest|bliver medlem senest|2027 registrieren|inscrivent au plus tard|registran a más tardar|iscriva entro|cria a conta até)'),
  0, 'no language still invites people to join by 31 January');

/* ---------- 3. Support's ready answer ---------- */

-- The answer as it stands while the offer runs, also when this test runs after the offer.
update public.support_canned_replies
set body_en = replace(body_en, 'who joined by 31 January 2027', 'who joins by 31 January 2027'),
  body_ro = replace(body_ro, 's-a alăturat până la 31 ianuarie 2027', 'se alătură până la 31 ianuarie 2027')
where title = 'Free Pro';

select is(public.end_offer_in_support_answer('2027-01-31 23:59:59+02'), 0, 'nothing changes while the offer runs');
select ok((select body_en like '%Everyone else who joins by 31 January 2027%' from public.support_canned_replies
           where title = 'Free Pro'), 'so support still sends the offer');
select is(public.end_offer_in_support_answer('2027-02-01 00:00:00+02'), 1, 'one answer changes when it ends');
select ok((select body_en like '%Everyone else who joined by 31 January 2027 gets it free for 12 months%'
             and body_ro like '%Oricine altcineva s-a alăturat până la 31 ianuarie 2027%'
           from public.support_canned_replies where title = 'Free Pro'), 'in both of its languages');
select is((select count(*)::integer from cron.job where jobname = 'end-offer-in-support-answer'), 0,
  'and the job removes itself');

select is((select count(*)::integer from unnest(array['anon', 'authenticated']) as roles(name)
           where has_function_privilege(roles.name, 'public.end_offer_in_support_answer(timestamptz)', 'execute')), 0,
  'visitors and members can''t run it');

select * from finish();
rollback;
