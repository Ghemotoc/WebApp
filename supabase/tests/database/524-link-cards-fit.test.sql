-- Database tests for LINKCARDS-FIT (canvas Versions 94 to 96, Robert, 12 Dec 2026): a link card
-- names a member by pen name, else "@username"; a classic keeps its author; the drawing's version
-- is 'v96', so every card is drawn again with the fit system.
-- What it proves:
-- - link_card_writer_name() gives the pen name, else "@" and the username (a blank pen name counts
--   as none), and visitors and members can't call it;
-- - the story card's writer and the writer card's name follow it;
-- - a public space's card details no longer carry its description (Version 97), and
--   space_search_head() sends the description for the space's own page only, never for a space
--   for under-16s (499 checks a thread's page gets the thread's title instead);
-- - the drawing's version is 'v96'.
-- No table or policy is added, so there is no new allowed and denied pair (CLAUDE.md rule 1); the
-- link_cards policy keeps its tests in 498.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

/* ---------- 1. The name ---------- */

select is(public.link_card_writer_name('inkwolf', 'Mara Ilie'), 'Mara Ilie', 'a pen name names the member');
select is(public.link_card_writer_name('inkwolf', null), '@inkwolf', 'with no pen name the card says @username');
select is(public.link_card_writer_name('inkwolf', '   '), '@inkwolf', 'a blank pen name counts as none');
select ok(not has_function_privilege('anon', 'public.link_card_writer_name(text, text)', 'execute'),
  'visitors can''t call the internal name function');
select ok(not has_function_privilege('authenticated', 'public.link_card_writer_name(text, text)', 'execute'),
  'members can''t call it either');

/* ---------- 2. The cards' details ---------- */

-- adult_writer's All ages "Stația meteo" (seed), first with its pen name, then without one. The
-- seed leaves it unpublished, and a card is drawn only for a published story, so the test
-- publishes it first.
update public.stories set first_published_at = now()
where id = '00000000-0000-4000-9000-000000000001' and first_published_at is null;
select is(public.link_card_story_details('00000000-0000-4000-9000-000000000001') ->> 'writer',
  (select pen_name from public.profiles where id = '00000000-0000-4000-8000-000000000001'),
  'a story card names a writer with a pen name by it');

update public.profiles set pen_name = null where id = '00000000-0000-4000-8000-000000000001';

select is(public.link_card_story_details('00000000-0000-4000-9000-000000000001') ->> 'writer',
  (select '@' || handle from public.profiles where id = '00000000-0000-4000-8000-000000000001'),
  'a story card names a writer without a pen name as @username');
select is(public.link_card_writer_details('00000000-0000-4000-8000-000000000001') ->> 'name',
  (select '@' || handle from public.profiles where id = '00000000-0000-4000-8000-000000000001'),
  'a writer card names a writer without a pen name as @username');

/* ---------- 3. A public space's card and page head (Version 97) ---------- */

select ok(not (public.link_card_space_details((select id from public.spaces where slug = 'fantasy-writers-circle')) ? 'line'),
  'a public space''s card no longer carries its description');
set local role anon;
select is(public.space_search_head('fantasy-writers-circle') ->> 'description',
  'For people who write fantasy: magic systems, invented worlds and stories based on Romanian folklore. Share chapters, ask for feedback and take part in the monthly prompt.',
  'a visitor gets a public space''s description for its page''s og:description');
select is(public.space_search_head('young-poets') ->> 'description', null,
  'a space for under-16s never sends its description');
reset role;

/* ---------- 4. Every card drawn again ---------- */

select is(public.link_card_drawing_version(), 'v96', 'the drawing''s version is Version 96''s');

select * from finish();
rollback;
