-- Database tests for the Plans page on the shared page design (story S1-E20-14).
-- What it proves:
-- - the hero's card of words may be left out, but not in one of the two main languages alone;
-- - today's version names the early member offer in the card and in one answer, in ten languages;
-- - the version of 1 February 2027 has no card and the later answer, and nothing else differs;
-- - a visitor gets the offer until 23:59 Romanian time on 31 January 2027 and not a minute longer;
-- - no price, no old tryout words and the same number of rows in every language;
-- - a line above the table says from when the limits hold, and it is the only new field there.
-- Who runs it: npx supabase test db. The versions are read from the table, so the test says the same
-- on any later day.
begin;

create extension if not exists pgtap with schema extensions;

select plan(17);

/* ---------- 1. The hero with a card of words ---------- */

-- A hero with the card's words given in each main language.
create function pg_temp.card_hero(english_words text, romanian_words text) returns jsonb
language sql as $$
  select jsonb_build_object('id', 'h', 'kind', 'hero', 'showcase', 'words_card',
    'en', jsonb_build_object('title', 'Plans', 'showcase_text', english_words),
    'ro', jsonb_build_object('title', 'Planuri', 'showcase_text', romanian_words));
$$;

select is(public.landing_block_extra_problems(pg_temp.card_hero('Join.', 'Vino.'), 'blocks.0'),
  '{}'::text[], 'a card with words in both main languages passes, with no picture to describe');
select is(public.landing_block_extra_problems(pg_temp.card_hero('', ''), 'blocks.0'),
  '{}'::text[], 'so does a hero without the card');
select is(public.landing_block_extra_problems(pg_temp.card_hero('Join.', ' '), 'blocks.0'),
  array['blocks.0.ro.showcase_text:empty'], 'a card missing its Romanian words is refused');
select is(public.landing_block_extra_problems(pg_temp.card_hero('', 'Vino.'), 'blocks.0'),
  array['blocks.0.en.showcase_text:empty'], 'and so is one missing its English words');
select ok('blocks.0.showcase:unknown' = any(public.landing_block_extra_problems(
    pg_temp.card_hero('Join.', 'Vino.') || '{"showcase": "sign"}', 'blocks.0')),
  'a kind nobody draws is still refused');

/* ---------- 2. The two versions ---------- */

-- The newest version with the offer card, and the newest one from 1 February 2027.
create temporary table plans_versions on commit drop as
  select versions.*, versions.content #>> '{blocks,0,en,showcase_text}' is not null as has_offer
  from public.landing_page_versions as versions
  join public.landing_pages as pages on pages.id = versions.page_id
  where pages.slug = 'plans' and versions.status = 'published'
    and versions.content #>> '{blocks,0,showcase}' = 'words_card';
-- Each version once per language, with its card and the answer to "What happens when plans open?".
create temporary table plans_words on commit drop as
  select has_offer, code,
    content #>> array['blocks', '0', code, 'showcase_text'] as card_words,
    content #>> array['blocks', '3', code, 'items', '1', 'answer'] as opening_answer
  from plans_versions cross join lateral unnest(languages) as codes (code);

select is((select array_agg(show_from order by show_from) from plans_versions where not has_offer),
  array[date '2027-02-01'], 'one version without the offer starts on 1 February 2027');
select is((select count(*)::integer from plans_words where has_offer
    and card_words ~ '\*\*.*Pro.*12.*\*\*' and card_words like '%2027%' and opening_answer like '%24%'),
  10, 'today''s version has the offer card in ten languages, with "Pro free for 12 months" in bold');
select is((select count(*)::integer from plans_words where not has_offer and card_words is null),
  10, 'the later version has no card in any language');
select is((select count(*)::integer from plans_words as later join plans_words as today using (code)
    where not later.has_offer and today.has_offer and later.opening_answer <> today.opening_answer),
  10, 'and its own answer in ten languages');
select is(
  (select later.content #- '{blocks,0}' #- '{blocks,2}' from plans_versions as later where not has_offer),
  (select today.content #- '{blocks,0}' #- '{blocks,2}' from plans_versions as today where has_offer),
  'the cards, the table and the closing box are the same in both');
select is((select count(*)::integer from plans_versions
    where content::text ~ '[€$]|tryout' or public.landing_page_problems('information', content) <> '{}'),
  0, 'both pass the checks of Publish, with no price and no tryout words');

-- Facts of 1 January 2027: what every member has today is not sold as a plan's own.
select is((select count(*)::integer from plans_versions cross join lateral unnest(languages) as codes (code)
    where btrim(coalesce(content #>> array['blocks', '2', code, 'intro'], '')) <> ''),
  20, 'both versions say above the table, in ten languages, from when it holds');
select is((select count(*)::integer from plans_versions
    where content #>> '{blocks,2,en,intro}' = 'From the day plans open'
      and content #>> '{blocks,2,en,rows}' like '%Version history | Bring back an earlier version | 14 days | 30 days | No limit%'
      and content #>> '{blocks,2,en,rows}' like '%Stats by date | See how a story did last month | Last 30 days | Up to 12 months | Any dates%'
      and content #>> '{blocks,2,en,rows}' !~* 'no ads|search engines'
      and content #>> '{blocks,1,en,plans}' !~* 'no ads|version'),
  2, 'the table and the cards say only what is or will be true');
select is((select string_agg(rules.field_name || ' ' || rules.longest || ' ' || rules.is_required, ', ')
    from public.landing_block_field_rules() as rules
    where rules.block_kind = 'plan_table' and rules.field_name = 'intro'),
  'intro 120 false', 'staff may write that line, and may leave it out');

/* ---------- 3. When each one shows ---------- */

-- The rule of landing_page_live_version(), for a moment given instead of now.
create function pg_temp.has_offer_at(moment timestamptz) returns boolean language sql as $$
  select has_offer from plans_versions
  where show_from <= (moment at time zone 'Europe/Bucharest')::date
  order by show_from desc, published_at desc limit 1;
$$;
select is(pg_temp.has_offer_at('2027-01-31 23:59:00+02'), true,
  'at 23:59 Romanian time on 31 January 2027 a visitor still reads the offer');
select is(pg_temp.has_offer_at('2027-02-01 00:00:00+02'), false,
  'at 00:00 on 1 February 2027 it is gone');
select is((public.landing_page_live_version(id)).content #>> '{blocks,0,showcase}', 'words_card',
  'and the page a visitor opens now is one of the two')
from public.landing_pages where slug = 'plans';

select * from finish();
rollback;
