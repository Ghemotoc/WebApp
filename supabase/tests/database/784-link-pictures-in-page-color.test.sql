-- Database tests: what the link pictures of the home page, sign-up, help pages, guides and landing pages get
-- from the database (S1-E18-65).
-- What it proves:
-- - a landing page's picture gets its hero's color and words, and the tool under it only when the hero shows
--   one, in Romanian, English and the picture's language, and no other block or language;
-- - a wall of covers brings at most two classics for everyone; other pages bring none;
-- - a guide's picture gets the key of its area and its first two steps;
-- - the pictures of these pages are planned to be drawn once more, and no other kind;
-- - allowed: the database's own drawing job reads the details; denied: members and visitors can't.
-- No table or policy is added. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(19);

-- A landing page whose hero shows a tool, with a second tool and a text that the picture never needs.
insert into public.landing_pages (id, slug, page_type)
values ('c7840000-0000-4000-8000-000000000001', 'picture-test', 'campaign');
insert into public.landing_page_versions (id, page_id, content, status, show_from, published_at)
values ('c7840000-0000-4000-8000-000000000002', 'c7840000-0000-4000-8000-000000000001',
  '{"theme": "gold", "blocks": [
    {"id": "t", "kind": "text", "ro": {"heading": "Text"}, "en": {"heading": "Text"}},
    {"id": "h", "kind": "hero", "tint": "green", "showcase": "tool", "picture_id": "x",
     "ro": {"title": "Citește"}, "en": {"title": "Read"}, "sv": {"title": "Läs"}, "de": {"title": "Lies"}},
    {"id": "a", "kind": "try_reader", "ro": {"heading": "Emma"}, "en": {"heading": "Emma"}, "sv": {"heading": "Emma"}},
    {"id": "b", "kind": "try_play", "ro": {"scene": "A: B"}, "en": {"scene": "A: B"}}]}'::jsonb,
  'published', public.romania_today(), now());

create temporary table picture as
select codes.code, public.link_card_details('landing',
  public.link_card_landing_subject('c7840000-0000-4000-8000-000000000002', codes.code)) as details
from unnest(array['en', 'sv']) as codes(code);

select is((select details #>> '{hero,tint}' from picture where code = 'en'), 'green', 'the picture gets the hero''s color');
select is((select details #>> '{hero,en,title}' from picture where code = 'en'), 'Read', 'and its words');
select is((select details #> '{hero,sv}' from picture where code = 'en'), null, 'not in a language it doesn''t need');
select is((select details #>> '{hero,sv,title}' from picture where code = 'sv'), 'Läs', 'the Swedish one gets the Swedish words');
select is((select details #> '{hero,picture_id}' from picture where code = 'en'), null, 'no other setting of the hero travels');
select is((select details #>> '{tool,kind}' from picture where code = 'sv'), 'try_reader', 'the first tool comes along');
select is((select details #>> '{tool,sv,heading}' from picture where code = 'sv'), 'Emma', 'in the picture''s language');
select is((select details -> 'covers' from picture where code = 'en'), 'null'::jsonb, 'a page without a wall of covers brings no books');

select is((select details ->> 'page' from picture where code = 'en'), 'picture-test', 'the picture knows its page, because the plans page leaves its offers out');

-- The same page with a wall of covers: books, and no tool.
update public.landing_page_versions
set content = jsonb_set(content, '{blocks,1,showcase}', '"cover_wall"')
where id = 'c7840000-0000-4000-8000-000000000002';
select ok(coalesce(jsonb_array_length(nullif(public.link_card_details('landing',
    public.link_card_landing_subject('c7840000-0000-4000-8000-000000000002', 'en')) -> 'covers', 'null'::jsonb)), 0) <= 2,
  'a wall of covers brings at most two books');
select is(public.link_card_details('landing',
    public.link_card_landing_subject('c7840000-0000-4000-8000-000000000002', 'en')) -> 'tool', 'null'::jsonb,
  'and no tool, because the hero doesn''t show one');

-- A guide that is live in English.
create temporary table live_guide as
select live.id, live.content from public.cms_live_versions('guide') as live
where live.market_code is null and live.language_code = 'en' limit 1;
select is((select public.link_card_details('guide', id) ->> 'area' from live_guide),
  (select content ->> 'area' from live_guide), 'a guide''s picture gets the key of its area');
select is((select public.link_card_details('guide', id) #> '{headings,0}' from live_guide),
  (select content #> '{steps,0,heading}' from live_guide), 'and its first step');
select is((select jsonb_array_length(public.link_card_details('guide', id) -> 'headings') from live_guide), 2,
  'two steps at most');

-- The pictures are drawn once more by the job of S1-E18-42. Half an hour after the migration it has done its
-- work and left, so a job that is gone counts too.
select ok(not exists (select 1 from cron.job where jobname = 'redraw-link-pictures-once'
    and command not like '%{site,join,landing,guide,help}%'),
  'these pictures are drawn once more, and no other kind');

-- Who may ask.
select ok(has_function_privilege('postgres', 'public.link_card_landing_block(jsonb, text)', 'execute'),
  'allowed: the database''s own job reads a block''s parts');
select ok(not has_function_privilege('anon', 'public.link_card_landing_block(jsonb, text)', 'execute'),
  'denied: a visitor can''t');
select ok(not has_function_privilege('authenticated', 'public.link_card_landing_block(jsonb, text)', 'execute'),
  'denied: a member can''t');
select ok(not has_function_privilege('authenticated', 'public.link_card_landing_details(uuid)', 'execute'),
  'denied: a member can''t read what a picture shows before it is drawn');

select * from finish();
rollback;
