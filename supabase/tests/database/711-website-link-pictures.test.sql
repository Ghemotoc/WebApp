-- Database tests: the pictures of the website's own shared links (S1-E18-41).
-- What it proves:
-- - a landing page's picture gets the colored end of its headline, in the page's language and in the two
--   languages it falls back to; a page without one keeps the details it had.
-- The pictures themselves are drawn again by the job in 713 (S1-E18-42).
-- No table or policy is added, so there is no new allowed and denied pair. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

insert into public.landing_pages (id, slug, page_type)
values ('c7110000-0000-4000-8000-000000000010', 'cards-711', 'information');
insert into public.landing_page_versions (id, page_id, status, content, show_from, published_at)
values ('c7110000-0000-4000-8000-000000000011', 'c7110000-0000-4000-8000-000000000010', 'published',
  '{"theme": "gold", "blocks": [{"id": "h", "kind": "hero", "ro": {"title": "Iarna", "intro": "Azi."},
     "en": {"title": "Every story starts", "title_accent": "tangled.", "intro": "Today."},
     "sv": {"title": "Alla berättelser börjar", "title_accent": "som ett trassel.", "intro": "Idag."}}]}'::jsonb,
  public.romania_today(), now());
create function pg_temp.hero(code text) returns jsonb language sql as $$
  select public.link_card_details('landing',
    public.link_card_landing_subject('c7110000-0000-4000-8000-000000000011', code)) -> 'hero';
$$;

select is(pg_temp.hero('en') #>> '{en,title_accent}', 'tangled.', 'the English picture gets the end of the headline');
select is(pg_temp.hero('sv') #>> '{sv,title_accent}', 'som ett trassel.', 'so does the Swedish one');
select is(pg_temp.hero('sv') #>> '{en,title_accent}', 'tangled.', 'and the English words it falls back to keep theirs');
select is(pg_temp.hero('ro') -> 'ro', '{"title": "Iarna", "intro": "Azi."}'::jsonb,
  'a headline without an end keeps the details it had');

select * from finish();
rollback;
