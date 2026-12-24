-- Database test: the four landing pages behind the top bar's Read, Write, Together and Classes
-- menus (bundle LANDING-CTA; boards A10d to A10g; migration
-- 20270205101123_landing_pages_write_read_together_classes).
-- Covers: the new fields and blocks are in landing_block_field_rules() (the hero's product
-- picture words, a quote's note, try_editor and first_chapter); a hero's picture must be one of the
-- four we draw and carry its description in both languages, while a hero without one still passes
-- (so every saved page keeps passing); the four pages are live for a visitor in both languages,
-- each opens with a hero that shows the product, and each passes the publish checks so staff can
-- edit them; the Classes page ends in "Write to us" (Contact us) and never calls class spaces
-- free; no page names the product in its search fields, because the link preview doesn't fill
-- {{productName}}.
-- No policy or table is added, so there is no allowed and denied pair; the visitor reads go
-- through landing_page(), as every landing page does. Test data: rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(20);

-- 1. The new fields and blocks, with their limits.
select is(
  (select count(*)::int from public.landing_block_field_rules()
   where block_kind = 'hero' and field_name like 'showcase\_%' and not is_required),
  7, 'the hero has seven optional product picture fields');
select is(
  (select longest from public.landing_block_field_rules()
   where block_kind = 'hero' and field_name = 'showcase_alt'),
  200, 'the product picture''s description holds up to 200 characters');
select is(
  (select is_required from public.landing_block_field_rules()
   where block_kind = 'quote' and field_name = 'note'),
  false, 'a quote''s note is optional, so saved quotes still pass');
select set_eq(
  $$select field_name from public.landing_block_field_rules() where block_kind = 'try_editor'$$,
  array['kicker', 'heading', 'body', 'button_label'],
  'Try the editor has a kicker, a heading, a line of words and its button');
select set_eq(
  $$select field_name from public.landing_block_field_rules()
    where block_kind = 'first_chapter' and is_required$$,
  array['heading', 'button_label'],
  'Read a first chapter needs its heading and its button words');

-- 2. A hero's product picture: allowed with its description, refused otherwise.
select is(
  public.landing_block_extra_problems(
    '{"kind": "hero", "showcase": "reader", "ro": {"showcase_alt": "Cititorul"}, "en": {"showcase_alt": "The reader"}}'::jsonb,
    'blocks.0'),
  '{}'::text[], 'a hero with the reader picture and its description in both languages passes');
select is(
  public.landing_block_extra_problems(
    '{"kind": "hero", "showcase": "poster", "ro": {"showcase_alt": "Afiș"}, "en": {"showcase_alt": "Poster"}}'::jsonb,
    'blocks.0'),
  array['blocks.0.showcase:unknown'], 'a picture we don''t draw is refused');
select is(
  public.landing_block_extra_problems(
    '{"kind": "hero", "showcase": "forum", "ro": {"showcase_alt": " "}, "en": {"showcase_alt": "A thread"}}'::jsonb,
    'blocks.0'),
  array['blocks.0.ro.showcase_alt:empty'], 'a picture needs its description in Romanian too');
select is(
  public.landing_block_extra_problems('{"kind": "hero", "ro": {}, "en": {}}'::jsonb, 'blocks.0'),
  '{}'::text[], 'a hero without a picture or a button still passes, as saved pages do');
select is(
  public.landing_block_extra_problems(
    '{"kind": "hero", "showcase": "editor", "ro": {"showcase_alt": "Editorul", "button_label": "Scrie"}, "en": {"showcase_alt": "The editor", "button_label": "Write"}}'::jsonb,
    'blocks.0'),
  array['blocks.0.link:empty'], 'a hero with a button still needs its link');

-- 3. A visitor reads the four pages, live, in English and Romanian.
set local role anon;
select is(
  (select count(*)::int from unnest(array['write', 'read', 'together', 'teachers']) as slugs (slug)
   where public.landing_page(slugs.slug)->>'state' = 'live'),
  4, 'a visitor sees the Write, Read, Together and Classes pages live');
select is(
  (select count(*)::int from unnest(array['write', 'read', 'together', 'teachers']) as slugs (slug)
   where public.landing_page(slugs.slug)->'content'->'blocks'->0->>'kind' = 'hero'
     and public.landing_page(slugs.slug)->'content'->'blocks'->0->>'showcase' is not null
     -- A page's own try box is read as text, so it needs no description (S1-E11-92).
     and (public.landing_page(slugs.slug)->'content'->'blocks'->0->>'showcase' = 'tool'
       or btrim(coalesce(public.landing_page(slugs.slug)->'content'->'blocks'->0->'ro'->>'showcase_alt', '')) <> '')),
  4, 'each page opens with a hero that shows the product, a picture described in Romanian');
select is(public.landing_page('write')->'content'->'blocks'->0->'en'->>'title',
  'Write stories online, one chapter at a time', 'the Write page opens with its English title');
select is(public.landing_page('read')->'content'->'blocks'->0->'ro'->>'title',
  'Citește povești online, gratuit. Pentru drumul dus și drumul întors.', 'the Read page has its Romanian title');
select is(public.landing_page('write')->'content'->'blocks'->1->>'kind', 'try_editor',
  'the Write page lets a visitor try the editor');
select is(public.landing_page('read')->'content'->'blocks'->1->>'kind', 'try_reader',
  'the Read page lets a visitor try the reader (S1-E11-94)');

-- 4. The Classes page speaks to teachers and ends in "Write to us" at Contact us.
select is(public.landing_page('teachers')->'content'->'blocks'->-1->>'link', '/contact',
  'the Classes page ends with a button to Contact us');
select ok(
  public.landing_page('teachers')->'content'->'blocks'->-1->'en'->>'button_label' = 'Write to us'
  and (public.landing_page('teachers')->'content')::text
    !~* '(class spaces? (is|are) free|spa(ț|t)iile de clas(ă|a) sunt gratuite|free for (state )?schools\.)',
  'the Classes page ends in "Write to us" and never calls class spaces free');
reset role;

-- 5. Every page passes the publish checks, and its search fields name no product.
select is(
  (select count(*)::int
   from public.landing_pages as pages
   where pages.slug in ('write', 'read', 'together', 'teachers')
     and pages.page_type = 'information'
     and cardinality(public.landing_page_problems(pages.page_type,
       (public.landing_page_live_version(pages.id)).content)) = 0),
  4, 'the four pages are information pages whose live versions pass the publish checks');
select is(
  (select count(*)::int
   from public.landing_pages as pages
   where pages.slug in ('write', 'read', 'together', 'teachers')
     and ((public.landing_page_live_version(pages.id)).content -> 'search')::text like '%{{productName}}%'),
  0, 'no search title or description holds {{productName}}, which link previews don''t fill');

select * from finish();
rollback;
