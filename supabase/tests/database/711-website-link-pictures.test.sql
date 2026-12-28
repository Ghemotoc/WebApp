-- Database tests: the pictures of the website's own shared links (S1-E18-41).
-- What it proves:
-- - a landing page's picture gets the colored end of its headline, in the page's language and in the two
--   languages it falls back to; a page without one keeps the details it had;
-- - the job that draws the old pictures again waits, then marks the home page's, the landing pages' and the
--   long titles', leaves short titles and stories alone, and removes itself; members can't start it.
-- No table or policy is added, so there is no new allowed and denied pair. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

/* ---------- 1. The whole headline ---------- */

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

/* ---------- 2. The old pictures, once ---------- */

insert into public.cms_versions (id, content_kind, entry_key, language_code, status, content, show_from, published_at)
select id::uuid, 'help_page', key, 'en', 'published', jsonb_build_object('title', title, 'body', 'Text'),
  public.romania_today(), now()
from (values ('c7110000-0000-4000-8000-000000000001', 'long-711', repeat('Long title ', 6)),
             ('c7110000-0000-4000-8000-000000000002', 'short-711', 'Short title')) as versions (id, key, title);
insert into public.link_cards (subject_kind, subject_id)
values ('story', '00000000-0000-4000-9000-000000000001')
on conflict on constraint link_cards_one_per_subject do nothing;
update public.link_cards set stale = false, drawn_version = 'before';

-- The migration's job may have done its work and left already, so it is planned again here.
select cron.schedule('redraw-website-link-pictures', '*/5 * * * *', 'select 1');

select is(public.redraw_website_link_pictures(now() + interval '1 minute'), 0, 'before its time it draws nothing');
select is((select count(*)::integer from public.link_cards where stale), 0, 'and marks nothing');
select ok(public.redraw_website_link_pictures(now()) > 0, 'at its time it finds pictures to draw');
select is((select count(*)::integer from public.link_cards where subject_kind in ('site', 'landing')
             and not (stale and drawn_version is null)), 0, 'the home page''s and every landing page''s');
select ok((select stale from public.link_cards where subject_id = 'c7110000-0000-4000-8000-000000000001'),
  'so is a help page with a long title');
select ok((select not stale from public.link_cards where subject_id = 'c7110000-0000-4000-8000-000000000002'),
  'a short title stays as it is');
select ok((select not stale and drawn_version = 'before' from public.link_cards
           where subject_kind = 'story' and subject_id = '00000000-0000-4000-9000-000000000001'), 'and so do stories');
select is((select count(*)::integer from cron.job where jobname = 'redraw-website-link-pictures'), 0,
  'the job removes itself');

select ok(not has_function_privilege('authenticated', 'public.redraw_website_link_pictures(timestamptz)', 'execute'),
  'members can''t start it');

select * from finish();
rollback;
