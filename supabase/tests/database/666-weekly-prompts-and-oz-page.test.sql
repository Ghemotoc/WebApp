-- Database test: the twelve weekly writing prompts and the page of the first one (S1-E11-101).
-- What it proves: a prompt starts every Monday from 4 January to 22 March 2027, with words in both
-- languages; the hub shows the newest one that has started; the page waits for 4 January, passes
-- Publish, is a campaign page in the plum theme and has every text in every language of the site; and Prompt
-- picks is off.
-- Personas: adult_writer (…01) for the hub. Test data: the migration's own rows, changed only inside
-- this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

/* ---------- 1. The prompts ---------- */

create temporary table weekly on commit drop as
  select * from public.writing_prompts
  where starts_on between date '2027-01-04' and date '2027-03-22' and deleted_at is null;

select is((select array_agg(starts_on order by starts_on) from weekly),
  (select array_agg(mondays.first_day::date order by mondays.first_day)
   from generate_series(timestamp '2027-01-04', timestamp '2027-03-22', interval '7 days') as mondays (first_day)),
  'a prompt starts every Monday from 4 January to 22 March 2027');
select is((select count(*)::integer from weekly where extract(isodow from starts_on) <> 1), 0,
  'and no other day in between');
select is((select count(*)::integer from weekly where prompt_ro = prompt_en), 0,
  'each prompt has its own words in Romanian');
select is((select count(distinct prompt_en)::integer from weekly), 12, 'no prompt is there twice');
select is((select count(*)::integer from weekly where prompt_ro ~ '[şţŞŢ]'), 0,
  'the Romanian words use the comma-below letters');

-- The hub: move the first two prompts to last week and this week, and the others stay ahead.
delete from public.writing_prompts where id not in (select id from weekly);
update public.writing_prompts
set starts_on = public.romania_today() + case starts_on
    when date '2027-01-04' then -7 when date '2027-01-11' then 0
    else 400 + (starts_on - date '2027-01-11') end;
select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select is((select array_agg(left(prompt_en, 30) order by starts_on desc) from public.writers_hub_prompts()),
  array['What if a storyteller stayed s', 'Reimagine The Wizard of Oz in '],
  'the hub shows the newest prompt that has started first, and none that is still ahead');
select set_config('role', 'postgres', true);

/* ---------- 2. The page of the first prompt ---------- */

create temporary table oz_page on commit drop as
  select pages.id, pages.page_type, versions.content, versions.show_from, versions.status
  from public.landing_pages as pages
  join public.landing_page_versions as versions on versions.page_id = pages.id
  where pages.slug = 'retell-the-wizard-of-oz';

select is((select row(page_type, status, show_from, content ->> 'theme')::text from oz_page),
  row('campaign', 'published', date '2027-01-04', 'plum')::text,
  'the page is one published campaign version in plum that shows from 4 January 2027');
select is((select public.landing_page_problems(page_type, content) from oz_page), '{}'::text[],
  'it passes Publish in the editor');
select is((select array_agg(blocks.block ->> 'kind' order by blocks.place)
           from oz_page, jsonb_array_elements(content -> 'blocks') with ordinality as blocks (block, place)
           where blocks.block ->> 'kind' <> 'featured'),
  array['hero', 'cards', 'text', 'steps', 'closing'],
  'its blocks are in the order of the layout for prompt pages');
-- One empty Romanian text would show visitors the whole page in English (LOCALISE-2).
select is((select count(*)::integer from oz_page, jsonb_array_elements(content -> 'blocks') as blocks (block)
           cross join lateral jsonb_each_text(blocks.block -> 'en') as english (field, words)
           where btrim(coalesce(blocks.block -> 'ro' ->> english.field, '')) = ''), 0,
  'every English text has a Romanian one');
select is((select array_agg(languages.code || ': ' || missing.words::text)
           from oz_page, unnest(array['sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']) as languages (code),
             lateral (select to_jsonb(public.landing_missing_words(content, languages.code)) as words) as missing
           where missing.words not in ('[]'::jsonb, 'null'::jsonb)), null,
  'and it has every text in the eight languages after them (S1-E18-21)');
select is((select content #>> '{blocks,0,link}' from oz_page), '/hub',
  'its main button, which the steps and the last band repeat, leads to the Writers'' hub');

/* ---------- 3. No promise that nobody keeps yet ---------- */

select is((select is_enabled from public.feature_flags where key = 'prompt_picks'), false,
  'Prompt picks is off, so the hub does not say that three stories are chosen');

select * from finish();
rollback;
