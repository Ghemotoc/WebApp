-- Database tests for the link picture of a classic that shows the book (S1-E18-67).
-- What it proves:
-- - no line of a story or a classic goes to the drawing any more;
-- - the picture of a classic from before the new look is drawn again when its link is asked for, once;
-- - nothing happens before the new look begins, for a member's story, a historical document, a picture that is
--   new or an address that doesn't exist;
-- - the older picture stays until the new one is there;
-- - a new story and a changed one are drawn before it, also when it has waited longer;
-- - after three failures it keeps its older picture, and asking again changes nothing;
-- - a visitor may ask, and can't call the parts behind it.
-- No table or policy is added. Test data: two classics, a historical document and a member's story; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(25);

insert into public.classic_authors (id, name, died_year)
values ('00000000-0000-4000-9400-000000000785', 'Test Author', 1889);
create temporary table books (slug text primary key, is_classic boolean, note text);
insert into books values ('t785-old', true, null), ('t785-other', true, null),
  ('t785-document', true, 'extremist_historical'), ('t785-member', false, null);
insert into public.stories (user_id, title, slug, category_id, language_code, rating, visibility,
  first_published_at, classic_author_id, context_note)
select '00000000-0000-4000-8000-000000000001', slug, slug,
  (select categories.id from public.categories order by categories.slug limit 1), 'en',
  case when note is null then 'all_ages' else '18_plus' end::public.story_rating, 'public', now(),
  case when is_classic then '00000000-0000-4000-9400-000000000785'::uuid end, note
from books;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'c785000' || row_number() over (order by slug), 1, 'One', 'It was cold.', 3,
  'published', 'One', 'It was cold.', 3, now()
from public.stories join books using (slug);
insert into public.link_cards (subject_kind, subject_id)
select 'story', stories.id from public.stories join books using (slug)
on conflict do nothing;

/** Sets when the new look begins. */
create function pg_temp.begin_at(moment timestamptz) returns void language sql as $$
  update public.settings set value = jsonb_build_object('starts_at', moment) where key = 'classic_link_pictures_start';
$$;
/** The test pictures that are due. */
create function pg_temp.due() returns text language sql as $$
  select coalesce(string_agg(stories.slug, ' ' order by stories.slug), 'none')
  from public.link_cards join public.stories on stories.id = link_cards.subject_id
  join books using (slug) where link_cards.stale;
$$;
/** What the page of a book gets to know about its picture. */
create function pg_temp.picture(book text) returns jsonb language sql as $$
  select public.get_link_preview(book) -> 'card';
$$;
-- Every picture was drawn two hours ago.
update public.link_cards set stale = false, claimed_at = null, file_path = gen_random_uuid() || '.png',
  alt_text = 'A card', drawn_at = now() - interval '2 hours',
  drawn_version = public.link_card_fingerprint(public.link_card_details(subject_kind, subject_id));

/* ---------- 1. No chapter text ---------- */

select is((select count(*)::integer from books join public.stories using (slug)
           where public.link_card_story_details(stories.id)::text like '%It was cold%'), 0,
  'no line of a book or a story goes to the drawing');
select is((select count(*)::integer from books join public.stories using (slug)
           where public.link_card_story_details(stories.id) ->> 'title' = slug), 4, 'their titles do');

/* ---------- 2. Before the new look begins ---------- */

select pg_temp.begin_at(now() + interval '10 minutes');
select is(pg_temp.picture('t785-old') -> 'is_outdated', null, 'no picture is old before the new drawing is out');
select public.ask_for_link_picture('t785-old');
select is(pg_temp.due(), 'none', 'so asking changes nothing yet');

/* ---------- 3. After that, as a visitor ---------- */

select pg_temp.begin_at(now() - interval '1 hour');
select is(pg_temp.picture('t785-old') ->> 'is_outdated', 'true', 'a classic''s picture from before shows no book');
select is(pg_temp.picture('t785-member') -> 'is_outdated', null, 'a member''s story has nothing to ask for');
select is(pg_temp.picture('t785-document') -> 'is_outdated', null, 'nor has a historical document');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select lives_ok($$select public.ask_for_link_picture(slug) from unnest(array['t785-old', 't785-member',
  't785-document', 'no-such-book', null]) as slug$$, 'a visitor may ask for any address');
select throws_ok('select public.link_card_lacks_book(null)', '42501', null, 'but not for the age of a picture');
select throws_ok('select public.link_card_story_details(gen_random_uuid())', '42501', null, 'nor for its details');
select throws_ok('select public.link_card_of(''story'', gen_random_uuid())', '42501', null, 'nor for any picture by its ID');
select set_config('role', 'postgres', true);
select is(pg_temp.due(), 't785-old', 'only the classic that was asked for is due, not every classic');
select isnt(pg_temp.picture('t785-old') ->> 'path', null, 'its older picture stays until the new one is there');

/* ---------- 4. The worker draws it, once ---------- */

create temporary table claimed as
select card from jsonb_array_elements(public.link_card_worker_claim(50) -> 'due') as card;
select is((select count(*)::integer from claimed where card -> 'details' ->> 'title' like 't785%'), 1, 'the worker gets that one');
select public.link_card_worker_save(jsonb_agg(jsonb_build_object('card_id', card -> 'card_id', 'version', card -> 'version',
  'file_path', '00000000-0000-4000-9000-000000000785.png', 'alt_text', 'The book')))
from claimed where card -> 'details' ->> 'title' = 't785-old';
select is(pg_temp.picture('t785-old'), '{"path": "00000000-0000-4000-9000-000000000785.png", "alt": "The book"}'::jsonb,
  'the link has the new picture under a new address');
select public.ask_for_link_picture('t785-old');
select is(pg_temp.due(), 'none', 'asking again draws nothing');
select is(pg_temp.picture('t785-other') ->> 'is_outdated', 'true', 'another classic waits until somebody asks');

/* ---------- 5. Members first ---------- */

/** The test picture that the worker draws next; the claim is given back. */
create function pg_temp.drawn_next() returns text language plpgsql as $$
declare
  claim jsonb := public.link_card_worker_claim(1) -> 'due' -> 0;
begin
  update public.link_cards set claimed_at = null where id = (claim ->> 'card_id')::uuid;
  return claim -> 'details' ->> 'title';
end;
$$;
select public.ask_for_link_picture('t785-other');
-- The classic has waited for a day; the trigger that sets the time is off while the test sets it.
alter table public.link_cards disable trigger link_cards_set_updated_at;
update public.link_cards set updated_at = now() - interval '1 day' where stale;
alter table public.link_cards enable trigger link_cards_set_updated_at;
update public.stories set title = 't785-member-new' where slug = 't785-member';
select is(pg_temp.drawn_next(), 't785-member-new', 'a member''s changed story is drawn before a classic that has waited longer');
-- The new title is on the pictures of its chapters too; they are not part of this test.
update public.link_cards set stale = false where subject_kind = 'chapter';
update public.link_cards set file_path = null, alt_text = null, drawn_version = null, stale = true
where subject_id = (select id from public.stories where slug = 't785-member');
select is(pg_temp.drawn_next(), 't785-member-new', 'and so is a story without a picture');
update public.link_cards set stale = false where subject_id = (select id from public.stories where slug = 't785-member');
select is(pg_temp.drawn_next(), 't785-other', 'then comes the classic');

/* ---------- 6. Three failures ---------- */

do $$
begin
  for attempt in 1..3 loop
    perform public.link_card_worker_release((public.link_card_worker_claim(1) -> 'due' -> 0 ->> 'card_id')::uuid, true);
  end loop;
end;
$$;
select public.ask_for_link_picture('t785-other');
select is(pg_temp.due(), 'none', 'after three failures, asking again changes nothing');
select isnt(pg_temp.picture('t785-other') ->> 'path', null, 'and the older picture stays');
-- The same when each call stops before it can say so.
update public.link_cards set stale = true, drawn_at = now() - interval '2 hours', draw_failures = 2,
  claimed_at = now() - interval '6 minutes'
where subject_id = (select id from public.stories where slug = 't785-other');
select public.link_card_worker_claim(1);
select public.ask_for_link_picture('t785-other');
select is(pg_temp.due(), 'none', 'nor when the drawing stopped three times without an answer');

/* ---------- 7. What went ---------- */

select hasnt_function('public', 'mark_poem_link_cards', 'the job for quoted poems is gone');
select is((select count(*)::integer from cron.job where jobname = 'mark-poem-link-cards'), 0, 'and not planned any more');

select * from finish();
rollback;
