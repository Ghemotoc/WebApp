-- Database tests for the link preview pictures in every language of the site (S1-E18-36; Robert, 24 Dec 2026).
-- What it proves:
-- - a card's language follows the story or member in any of the ten languages, else English;
-- - Romanian and English landing cards keep the details they had, so no such picture is drawn again; a page
--   has a card only in the languages it is written in;
-- - a page asks for a card in its language and gets the English one until that is drawn;
-- - a private space's page gets the no-name picture in each language, and never the space's name;
-- - a story's preview names its genre in every language;
-- - the worker passes over unchanged cards without giving up the call;
-- - the job waits, adds the missing website cards, makes due only cards in the eight languages, and removes
--   itself; members and visitors can't call it.
-- No table or policy is added, so there is no new allowed and denied pair (CLAUDE.md rule 1).
begin;

create extension if not exists pgtap with schema extensions;

select plan(37);

create function pg_temp.draw(kind text, subject uuid, file_number integer) returns void
language sql security definer as $$
  insert into public.link_cards (subject_kind, subject_id) values (kind, subject)
  on conflict on constraint link_cards_one_per_subject do nothing;
  update public.link_cards set stale = false, claimed_at = null, alt_text = 'Alt ' || kind,
    file_path = 'a6970000-0000-4000-8000-' || lpad(file_number::text, 12, '0') || '.png'
  where subject_kind = kind and subject_id = subject;
$$;
create function pg_temp.file_of(card jsonb) returns integer language sql as $$
  select right(split_part(card ->> 'path', '.', 1), 12)::integer;
$$;
-- Every card counts as drawn from what it shows today, and no book as just added.
create function pg_temp.settle_cards() returns void language sql as $$
  update public.link_cards set stale = false, claimed_at = null, draw_failures = 0,
    drawn_version = public.link_card_fingerprint(public.link_card_details(subject_kind, subject_id));
  update public.classic_works set created_at = now() - interval '1 day';
$$;

/* ---------- 1. A card's language ---------- */

select is(public.link_card_language(given), expected, format('a card for "%s" is in %s', given, expected))
from (values ('sv', 'sv'), ('pt-BR', 'pt'), ('no', 'nb'), ('ro', 'ro'), ('ron', 'ro'), ('ru', 'en'), (null, 'en'))
  as languages (given, expected);
select is((select count(*)::integer from unnest(public.interface_language_codes()) as codes (code)
    where public.link_card_details('class', public.link_card_fixed_subject(codes.code))
      = jsonb_build_object('kind', 'class', 'language', codes.code)), 10,
  'the class card exists in all ten languages');
select is(public.link_card_details('class', gen_random_uuid()), null, 'and for nothing else');

/* ---------- 2. Landing pages ---------- */

insert into public.landing_pages (id, slug, page_type)
values ('c6970000-0000-4000-8000-000000000010', 'cards-697', 'information');
insert into public.landing_page_versions (id, page_id, status, content, show_from, published_at)
values ('c6970000-0000-4000-8000-000000000011', 'c6970000-0000-4000-8000-000000000010', 'published',
  '{"theme": "gold", "blocks": [{"id": "h", "kind": "hero", "ro": {"title": "Iarna", "intro": "Azi."},
     "en": {"title": "Winter", "intro": "Today."}, "sv": {"title": "Vinter", "intro": "Idag."},
     "de": {"title": " "}}]}'::jsonb,
  public.romania_today(), now());
create temporary table landing (code text primary key, subject uuid);
insert into landing select code, public.link_card_landing_subject('c6970000-0000-4000-8000-000000000011', code)
from unnest(array['ro', 'en', 'sv', 'de']) as codes (code);
grant select on landing to anon;

select is((select string_agg(code, ' ' order by code) from landing
           join public.link_cards on subject_kind = 'landing' and subject_id = subject and stale), 'en ro sv',
  'publishing a page gives it a card in each language it is written in, not in one with an empty title');
select is(public.link_card_details('landing', (select subject from landing where code = 'en')) -> 'hero',
  '{"ro": {"title": "Iarna", "intro": "Azi."}, "en": {"title": "Winter", "intro": "Today."}}'::jsonb,
  'the English card''s details are as they were, so it is not drawn again');
select is(public.link_card_details('landing', (select subject from landing where code = 'sv')) #>> '{hero,sv,title}',
  'Vinter', 'the Swedish card carries the Swedish words');
select is(public.link_card_details('landing', (select subject from landing where code = 'de')), null,
  'a language the page isn''t written in has no card');

/* ---------- 3. The card a page asks for ---------- */

insert into public.cms_versions (id, content_kind, entry_key, language_code, status, content, show_from, published_at)
select id::uuid, 'help_page', 'help-697', code, 'published', jsonb_build_object('title', title, 'body', 'Text'),
  public.romania_today(), now()
from (values ('c6970000-0000-4000-8000-000000000001', 'en', 'Help'),
             ('c6970000-0000-4000-8000-000000000002', 'sv', 'Hjälp')) as versions (id, code, title);
select ok((select stale from public.link_cards where subject_kind = 'help'
           and subject_id = 'c6970000-0000-4000-8000-000000000002'), 'a Swedish help page gets a card of its own');
select pg_temp.draw('help', 'c6970000-0000-4000-8000-000000000001', 1);
select pg_temp.draw('landing', (select subject from landing where code = 'en'), 2);
select pg_temp.draw('site', public.link_card_fixed_subject('en'), 3);
update public.link_cards set file_path = null, alt_text = null
where subject_kind in ('site', 'invite') and subject_id = public.link_card_fixed_subject('sv');

set local role anon;
select is(pg_temp.file_of(public.website_link_card('help_page', 'help-697', 'sv')), 1,
  'a Swedish help page shows the English picture until its own is drawn');
select is(pg_temp.file_of(public.landing_link_card('cards-697', 'sv')), 2, 'so does a landing page');
select is(pg_temp.file_of(public.website_link_card('home_page', null, 'sv')), 3, 'and the home page');
reset role;
select pg_temp.draw('help', 'c6970000-0000-4000-8000-000000000002', 4);
select pg_temp.draw('landing', (select subject from landing where code = 'sv'), 5);
select pg_temp.draw('site', public.link_card_fixed_subject('sv'), 6);
select pg_temp.draw('invite', public.link_card_fixed_subject('sv'), 7);
set local role anon;
select is(array[pg_temp.file_of(public.website_link_card('help_page', 'help-697', 'sv')),
    pg_temp.file_of(public.landing_link_card('cards-697', 'sv')),
    pg_temp.file_of(public.website_link_card('home_page', null, 'sv')),
    pg_temp.file_of(public.website_link_card('invite', null, 'sv'))], array[4, 5, 6, 7],
  'then each shows the Swedish one');
select is(pg_temp.file_of(public.landing_link_card('cards-697', 'de')), 2,
  'a page that isn''t written in German keeps the English picture');
reset role;

/* ---------- 4. Private spaces ---------- */

select pg_temp.draw('private_space', public.link_card_fixed_subject('en'), 8);
select pg_temp.draw('private_space', public.link_card_fixed_subject('sv'), 9);
create temporary table private_head as select public.space_search_head('young-poets') as head;
select is((select pg_temp.file_of(head -> 'card') from private_head), 8,
  'a private space''s picture is the English one unless the link asks for another');
select is((select pg_temp.file_of(head #> '{cards,sv}') from private_head), 9, 'and it exists in Swedish');
select ok((select not (head ->> 'indexable')::boolean and head ->> 'description' is null
  and head::text not ilike '%poets%' from private_head), 'without the space''s name');

/* ---------- 5. The genre ---------- */

create temporary table swedish_story as
select 'c6970000-0000-4000-8000-000000000020'::uuid as id, 'story-697'::text as slug;
insert into public.stories (id, user_id, title, slug, category_id, language_code, rating, visibility, first_published_at)
select id, '00000000-0000-4000-8000-000000000001', 'Saltet', slug,
  (select categories.id from public.categories where categories.slug = 'fiction'), 'sv', 'all_ages', 'public', now()
from swedish_story;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select id, '00000000-0000-4000-8000-000000000001', 'c6970001', 1, 'Ett', 'Text', 1, 'published', 'Ett', 'Text', 1, now()
from swedish_story;
insert into public.link_cards (subject_kind, subject_id) select 'story', id from swedish_story
on conflict on constraint link_cards_one_per_subject do nothing;
update public.genres set names = names || '{"sv": "Mysterier"}' where slug = 'mystery';
update public.genres set names = names - 'de' where slug = 'mystery';
update public.stories set genre_slugs = array['mystery']
where id = (select id from swedish_story);
select is(public.get_link_preview((select slug from swedish_story)) ->> 'genre', 'Mysterier',
  'a Swedish story''s genre is in Swedish');
select is((select array_agg(public.get_link_preview((select slug from swedish_story)) #>> array['genre_names', code]
                            order by code) from unnest(array['de', 'en', 'sv']) as codes (code)),
  array['Mystery', 'Mystery', 'Mysterier'],
  'the preview has it in every language, in English where the genre has no name yet');
select is(public.link_card_story_details((select id from swedish_story)) ->> 'language', 'sv',
  'and its one picture is in Swedish');

/* ---------- 6. The worker ---------- */

select pg_temp.settle_cards();
-- Ten unchanged cards that waited longest, then the changed one.
update public.link_cards set stale = true
where id in (select id from public.link_cards where drawn_version is not null
             and subject_kind = 'help' order by id limit 10);
update public.link_cards set stale = true, drawn_version = 'old'
where subject_kind = 'story' and subject_id = (select id from swedish_story);
select is(jsonb_array_length(public.link_card_worker_claim(1) -> 'due'), 1,
  'a call finds the changed card behind unchanged ones');
select pg_temp.settle_cards();
update public.link_cards set stale = true, drawn_version = 'old'
where id in (select id from public.link_cards where drawn_version is not null and subject_kind = 'help'
             order by id limit 3);
select is(jsonb_array_length(public.link_card_worker_claim(2) -> 'due'), 2,
  'and never claims more than it was asked to draw');

/* ---------- 7. The job ---------- */

create function pg_temp.start_walk(starts_at timestamptz) returns void language sql as $$
  update public.settings set value = jsonb_build_object('starts_at', starts_at, 'looked', 0, 'marked', 0,
    'added', 0, 'is_done', false) where key = 'link_card_languages_walk';
$$;
select pg_temp.settle_cards();
select pg_temp.start_walk(now() + interval '30 minutes');
select is(public.mark_link_cards_in_every_language(), 0, 'the job waits half an hour for the drawing to go out');
select pg_temp.start_walk(now() - interval '1 minute');
update public.link_cards set stale = true where subject_kind = 'site';
select is(public.mark_link_cards_in_every_language(), 0, 'it waits while other cards are due');
select pg_temp.settle_cards();
delete from public.link_cards where subject_kind in ('site', 'join', 'invite', 'private_space', 'class');
select is(public.mark_link_cards_in_every_language(7), 7, 'it adds the missing website cards in small groups');
select public.add_missing_website_link_cards(10000);
select is((select count(*)::integer from public.link_cards
           where subject_kind in ('site', 'join', 'invite', 'private_space', 'class')), 50,
  'until the five fixed cards are there in ten languages');
select pg_temp.settle_cards();
update public.link_cards set drawn_version = 'old' where subject_kind in ('story', 'chapter', 'writer', 'space', 'thread');
select public.mark_link_cards_in_every_language(10000);
select is((select string_agg(distinct coalesce(public.link_card_details(subject_kind, subject_id) ->> 'language', 'none'), ' ')
           from public.link_cards where stale), 'sv', 'then it makes due only cards in the eight languages');
select is((select count(*)::integer from public.link_cards where stale and file_path is null and subject_kind = 'help'), 0,
  'and touches no website card');
select pg_temp.settle_cards();
select pg_temp.start_walk(now() - interval '1 minute');
update public.stories set language_code = 'ro', rating = '18_plus' where id = (select id from swedish_story);
select pg_temp.settle_cards();
select public.mark_link_cards_in_every_language(10000);
select ok((select stale and drawn_version is null from public.link_cards
           where subject_kind = 'story' and subject_id = (select id from swedish_story)),
  'a Romanian story for adults is drawn again too, because its label was cut');
select pg_temp.settle_cards();
select public.mark_link_cards_in_every_language(10000);
select is((select count(*)::integer from cron.job where jobname = 'mark-link-cards-in-every-language'), 0,
  'and removes itself after the last card');
set local role authenticated;
select throws_ok('select public.mark_link_cards_in_every_language()', '42501', null, 'a member can''t call it');
set local role anon;
select throws_ok('select public.add_missing_website_link_cards(1)', '42501', null, 'nor can a visitor');
reset role;

select * from finish();
rollback;
