-- Database tests for LINKCARDS-FIT (canvas Versions 94 to 96, Robert, 12 Dec 2026): a link card
-- names a member by pen name, else "@username"; a classic keeps its author; the drawing's version
-- is 'v96', so every card is drawn again with the fit system.
-- What it proves:
-- - link_card_writer_name() gives the pen name, else "@" and the username (a blank pen name counts
--   as none), and visitors and members can't call it;
-- - the story card's writer and the writer card's name follow it;
-- - the drawing's version is 'v96'.
-- No table or policy is added, so there is no new allowed and denied pair (CLAUDE.md rule 1); the
-- link_cards policy keeps its tests in 498.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

/* ---------- 1. The name ---------- */

select is(public.link_card_writer_name('inkwolf', 'Mara Ilie'), 'Mara Ilie', 'a pen name names the member');
select is(public.link_card_writer_name('inkwolf', null), '@inkwolf', 'with no pen name the card says @username');
select is(public.link_card_writer_name('inkwolf', '   '), '@inkwolf', 'a blank pen name counts as none');
select ok(not has_function_privilege('anon', 'public.link_card_writer_name(text, text)', 'execute'),
  'visitors can''t call the internal name function');
select ok(not has_function_privilege('authenticated', 'public.link_card_writer_name(text, text)', 'execute'),
  'members can''t call it either');

/* ---------- 2. The cards' details ---------- */

-- adult_writer's All ages "Stația meteo" (seed), first with its pen name, then without one.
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

/* ---------- 3. Every card drawn again ---------- */

select is(public.link_card_drawing_version(), 'v96', 'the drawing''s version is Version 96''s');

select * from finish();
rollback;
