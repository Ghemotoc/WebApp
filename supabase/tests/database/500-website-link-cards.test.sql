-- Database tests for the website's link preview cards: the site, join and invitation cards, help
-- pages, writing guides and landing pages (NEWLOOK-13b part 2b; board P05; Robert, 11 Dec 2026,
-- 07:01 UTC: "Supabase, on each change").
-- What it proves:
-- - the migration gives the site, join and invitation cards one card a language (Romanian and
--   English), and every live guide its card;
-- - the site card's details carry the live home page's words and at most two covers; the
--   invitation card carries no home page words (it names no offer);
-- - publishing a help page gives it a card, due for drawing; a draft gets none; its details carry
--   the title and only the start of the text;
-- - a guide's details carry its title, minutes and its area's title;
-- - publishing a landing page version gives it a card in each language; archiving the page
--   withdraws the details;
-- - a home page change makes the site and join cards due again; the hourly job makes drawn cards
--   due again;
-- - visitors (anon) get a drawn card from website_link_card() and landing_link_card(), the site
--   card for a page without its own, and can't read a card's details.
begin;

create extension if not exists pgtap with schema extensions;

select plan(21);

-- Security definer helpers: the test reads and draws cards as the table's owner would.
create function pg_temp.card_stale(kind text, subject uuid) returns boolean language sql security definer as $$
  select stale from public.link_cards where subject_kind = kind and subject_id = subject;
$$;
-- Gives a card a drawn file, as link_card_worker_save() would, so the head functions point at it.
create function pg_temp.draw(kind text, subject uuid, file_name text) returns void language sql as $$
  update public.link_cards set file_path = file_name, alt_text = 'Alt ' || kind, stale = false
  where subject_kind = kind and subject_id = subject;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. The cards one a language ---------- */

select is((select count(*)::integer from public.link_cards
           where subject_kind in ('site', 'join', 'invite')
             and subject_id in (public.link_card_fixed_subject('ro'), public.link_card_fixed_subject('en'))),
  6, 'the site, join and invitation cards each have one card a language');

select is(public.link_card_details('site', public.link_card_fixed_subject('ro')) ->> 'language', 'ro',
  'the Romanian site card is in Romanian');
select isnt(public.link_card_details('site', public.link_card_fixed_subject('ro')) #>> '{home,headlineFirst}', null,
  'the site card carries the live home page''s headline');
select ok(jsonb_array_length(public.link_card_details('site', public.link_card_fixed_subject('en')) -> 'covers') <= 2,
  'the site card draws at most two covers');
select is(public.link_card_details('invite', public.link_card_fixed_subject('en')) -> 'home', null,
  'the invitation card carries no home page words, so it names no offer');

/* ---------- 2. Help pages ---------- */

insert into public.cms_versions (id, content_kind, entry_key, language_code, content, status, show_from, published_at)
values
  ('c5000000-0000-4000-8000-000000000001', 'help_page', 'link-card-help', 'ro',
   jsonb_build_object('title', 'Cum raportezi', 'body', repeat('Un rând de ajutor. ', 200)),
   'published', public.romania_today(), now()),
  ('c5000000-0000-4000-8000-000000000002', 'help_page', 'link-card-draft', 'ro',
   jsonb_build_object('title', 'Ciornă', 'body', 'Încă nu.'), 'draft', null, null);

select ok(pg_temp.card_stale('help', 'c5000000-0000-4000-8000-000000000001'),
  'publishing a help page gives it a card, due for drawing');
select is(pg_temp.card_stale('help', 'c5000000-0000-4000-8000-000000000002'), null,
  'a draft help page gets no card');
select is(public.link_card_details('help', 'c5000000-0000-4000-8000-000000000001') ->> 'title', 'Cum raportezi',
  'the help card names its page');
select is(length(public.link_card_details('help', 'c5000000-0000-4000-8000-000000000001') ->> 'body'), 1200,
  'and carries only the start of a long page''s text');

/* ---------- 3. Writing guides ---------- */

create temporary table live_guide on commit drop as
select live.id, live.content from public.cms_live_versions('guide') as live
where live.market_code is null and live.language_code = 'en'
limit 1;

select isnt((select pg_temp.card_stale('guide', id) from live_guide), null,
  'a live guide has a card from the start');
select is((select public.link_card_details('guide', id) ->> 'title' from live_guide),
  (select content ->> 'title' from live_guide), 'the guide card names its guide');
select isnt((select public.link_card_details('guide', id) ->> 'area' from live_guide), null,
  'and its area, in the guide''s language');

/* ---------- 4. Landing pages ---------- */

with page as (
  insert into public.landing_pages (id, slug, page_type)
  values ('c5000000-0000-4000-8000-000000000010', 'card-de-concurs', 'contest') returning id
)
insert into public.landing_page_versions (id, page_id, status, content, show_from, published_at)
select 'c5000000-0000-4000-8000-000000000011', page.id, 'published',
  jsonb_build_object('theme', 'gold', 'blocks', jsonb_build_array(
    '{"id": "h", "kind": "hero", "ro": {"title": "Concursul de iarnă", "intro": "Scrie azi."}, "en": {"title": "The winter contest", "intro": "Write today."}}'::jsonb)),
  public.romania_today(), now()
from page;

select ok(pg_temp.card_stale('landing',
    public.link_card_landing_subject('c5000000-0000-4000-8000-000000000011', 'ro'))
  and pg_temp.card_stale('landing',
    public.link_card_landing_subject('c5000000-0000-4000-8000-000000000011', 'en')),
  'publishing a landing page gives it a card in each language, due for drawing');
select is(public.link_card_details('landing',
    public.link_card_landing_subject('c5000000-0000-4000-8000-000000000011', 'ro')) #>> '{hero,ro,title}',
  'Concursul de iarnă', 'the landing card carries the hero''s words');

/* ---------- 5. What makes cards due again ---------- */

select pg_temp.draw('site', public.link_card_fixed_subject('ro'), 'a5000000-0000-4000-8000-000000000001.png');
select pg_temp.draw('join', public.link_card_fixed_subject('ro'), 'a5000000-0000-4000-8000-000000000002.png');
update public.cms_versions set content = content || '{"lede": "Altă introducere."}'::jsonb
where id = (select id from public.cms_live_versions('home_page') as live
            where live.entry_key = 'home' and live.market_code is null and live.language_code = 'ro');
select ok(pg_temp.card_stale('site', public.link_card_fixed_subject('ro'))
  and pg_temp.card_stale('join', public.link_card_fixed_subject('ro')),
  'a home page change makes the site and join cards due again');

select pg_temp.draw('help', 'c5000000-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000003.png');
select ok(public.link_card_mark_website_due() >= 1
  and pg_temp.card_stale('help', 'c5000000-0000-4000-8000-000000000001'),
  'the hourly job makes a drawn website card due again');

/* ---------- 6. What visitors get ---------- */

select pg_temp.draw('site', public.link_card_fixed_subject('ro'), 'a5000000-0000-4000-8000-000000000001.png');
select pg_temp.draw('join', public.link_card_fixed_subject('ro'), 'a5000000-0000-4000-8000-000000000002.png');
select pg_temp.draw('help', 'c5000000-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000003.png');
select pg_temp.draw('landing', public.link_card_landing_subject('c5000000-0000-4000-8000-000000000011', 'ro'),
  'a5000000-0000-4000-8000-000000000004.png');

set local role anon;
select is(public.website_link_card('help_page', 'link-card-help', 'ro') ->> 'path', 'a5000000-0000-4000-8000-000000000003.png',
  'a visitor gets a help page''s own card');
select is(public.website_link_card('help_page', 'no-such-page', 'ro') ->> 'path', 'a5000000-0000-4000-8000-000000000001.png',
  'and the site card for a page without one');
select is(public.landing_link_card('card-de-concurs', 'ro') ->> 'path', 'a5000000-0000-4000-8000-000000000004.png',
  'a visitor gets a landing page''s card in the address''s language');
select throws_ok($$ select public.link_card_details('site', '00000000-0000-4000-8000-000000000000') $$,
  '42501', null, 'a visitor can''t read a card''s details');
reset role;

-- Archiving the page withdraws its card's details, so the worker withdraws the file.
update public.landing_pages set archived_at = now() where id = 'c5000000-0000-4000-8000-000000000010';
select is(public.link_card_details('landing',
    public.link_card_landing_subject('c5000000-0000-4000-8000-000000000011', 'ro')), null,
  'an archived landing page''s card has no details left');

select * from finish();
rollback;
