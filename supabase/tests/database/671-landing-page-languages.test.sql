-- Database test: a landing page in more languages than Romanian and English (story S1-E18-21;
-- migration …_s1_e18_21_landing_pages_every_language).
-- Covers: with no other language's words nothing changes; a complete language reaches its readers
-- once it is open, and only them; one missing text means the whole English page (LOCALISE-2); an
-- unfinished language never stops staff from publishing, a wrong finished one does; a language the
-- site doesn't know is refused; every language on the site's list works without a new migration;
-- the sitemap lists the complete languages only; the list can't be written by hand.
-- No policy or table is added; the reads are made as a visitor, as the site does. Every change is
-- rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

-- This test is about closed languages. The site's own ones opened with S1-E18-22, so they are closed
-- again here, inside the test's transaction.
update public.languages set status = 'closed' where is_interface and code not in ('en', 'ro');

-- The live version of the About us page, which the migrations load.
create function pg_temp.live() returns public.landing_page_versions language sql as $$
  select live from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = 'about';
$$;
-- Gives every block the English words as its words in one language.
create function pg_temp.with_language(content jsonb, code text) returns jsonb language sql as $$
  select jsonb_set(content, '{blocks}', (
    select jsonb_agg(block || jsonb_build_object(code, block -> 'en') order by place)
    from jsonb_array_elements(content -> 'blocks') with ordinality as blocks (block, place)));
$$;
create function pg_temp.save(content jsonb) returns void language sql as $$
  update public.landing_page_versions set content = save.content where id = (pg_temp.live()).id;
$$;
create function pg_temp.languages() returns text[] language sql as $$
  select (pg_temp.live()).languages;
$$;
-- The pages as they were with Romanian and English only: the finished translations (S1-E18-05 and the
-- later languages) go away for this test.
update public.landing_page_versions set content = public.landing_content_in(content, array['en', 'ro']);
-- The content the test starts from.
create temporary table started as select (pg_temp.live()).content as content;
grant select on started to anon;

/* ---------- 1. Romanian and English only: nothing changes ---------- */

select is(pg_temp.languages(), array['en', 'ro'], 'a page with Romanian and English has those two');
select is(public.landing_page('about') -> 'content', (select content from started),
  'a reader gets the page''s words exactly as stored');
select is(public.landing_page('about', 'sv') -> 'languages', '["en", "ro"]',
  'a Swedish reader hears that the page has no Swedish');
select ok(not exists (select 1 from public.landing_page_versions where languages <> array['en', 'ro']),
  'and so does every other page');

/* ---------- 2. Swedish is complete, first closed and then open ---------- */

select pg_temp.save(pg_temp.with_language(content, 'sv')) from started;
select is(pg_temp.languages(), array['en', 'ro', 'sv'], 'with every text in Swedish, Swedish is complete');
select is(public.landing_page('about', 'sv') -> 'languages', '["en", "ro"]',
  'while Swedish is closed, nobody is offered it');
select ok(not (public.landing_page('about', 'sv') -> 'content' -> 'blocks' -> 0 ? 'sv'),
  'and its words are not sent');

update public.languages set status = 'open' where code = 'sv';

set local role anon;
select is(public.landing_page('about', 'sv') -> 'languages', '["en", "ro", "sv"]',
  'once Swedish is open, a visitor is offered it');
select is(public.landing_page('about', 'sv') -> 'content' -> 'blocks' -> 0 -> 'sv',
  public.landing_page('about', 'sv') -> 'content' -> 'blocks' -> 0 -> 'en',
  'and gets its words');
select is(public.landing_page('about') -> 'content', (select content from started),
  'a reader in English gets no Swedish words, so their page is no bigger');
reset role;

select ok(exists (select 1 from public.sitemap_entries() where path like '%/sv/c/about'),
  'the sitemap lists the Swedish page');
select ok(not exists (select 1 from public.sitemap_entries() where path like '%/sv/c/write'),
  'and not a page that has no Swedish');

/* ---------- 3. One text is missing ---------- */

select pg_temp.save(jsonb_set(pg_temp.with_language(content, 'sv'), '{blocks,0,sv,title}', '" "'))
from started;
select is(public.landing_missing_words((pg_temp.live()).content, 'sv'), array['blocks.0.sv.title'],
  'the missing text is named');
select is(pg_temp.languages(), array['en', 'ro'], 'and Swedish is no longer complete');
select is(public.landing_page('about', 'sv') -> 'languages', '["en", "ro"]',
  'so a Swedish reader gets the English page');
select is(public.landing_page_problems('information', (pg_temp.live()).content), '{}'::text[],
  'staff can still publish the page');
select ok(not exists (select 1 from public.sitemap_entries() where path like '%/sv/c/about'),
  'and the sitemap leaves the Swedish address out');

/* ---------- 4. A finished text that is wrong ---------- */

select pg_temp.save(jsonb_set(pg_temp.with_language(content, 'sv'), '{blocks,0,sv,title}',
  to_jsonb(repeat('a', 400)))) from started;
select is(public.landing_page_problems('information', (pg_temp.live()).content),
  array['blocks.0.sv.title:too_long'], 'a text that is too long is named with its language');
select is(pg_temp.languages(), array['en', 'ro'], 'and the language is not shown');

/* ---------- 5. Only the site's own languages ---------- */

select throws_ok($$ select pg_temp.save(pg_temp.with_language(content, 'xx')) from started $$,
  '23514', null, 'a language the site doesn''t know is refused');
select throws_ok($$ select pg_temp.save(jsonb_set(content, '{blocks,0,sv}', '"Hej"')) from started $$,
  '23514', null, 'a language that isn''t a group of words is refused');

select pg_temp.save((
  select pg_temp.with_language(pg_temp.with_language(pg_temp.with_language(pg_temp.with_language(
    pg_temp.with_language(pg_temp.with_language(pg_temp.with_language(pg_temp.with_language(
      content, 'sv'), 'nb'), 'da'), 'de'), 'fr'), 'es'), 'it'), 'pt') from started));
select is(pg_temp.languages(), array['en', 'ro'] || public.landing_other_languages((pg_temp.live()).content),
  'every other language can be added without a new migration');
select is(cardinality(pg_temp.languages()), cardinality(public.interface_language_codes()),
  'which makes every language of the site');

/* ---------- 6. The list is worked out, never written ---------- */

update public.landing_page_versions set languages = array['en', 'ro', 'xx'] where id = (pg_temp.live()).id;
select ok(not 'xx' = any (pg_temp.languages()), 'nobody can write the list by hand');

select * from finish();
rollback;
