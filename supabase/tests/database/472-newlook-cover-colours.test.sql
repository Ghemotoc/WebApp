-- Database tests for the twelve new-look cover colours (bundle NEWLOOK-1b; Rules › Cover colours
-- of the handover doc, board Q01-Covers; the colour map approved by Robert, 4 Dec 2026, 21:13 UTC).
-- What it proves:
-- - a drawn cover accepts each of the twelve colours, as its design and as its background
--   (allowed), and a pattern with any of them as its accent;
-- - a colour from before the new look, an unknown colour and a painted classic's design are
--   refused (denied);
-- - a story archived before the move comes back in the new colours (archived_story_as_draft).
-- Seed story …9000…01 belongs to adult_writer. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

-- Every one of the twelve, as a plain design with itself as the background.
select lives_ok(
  $test$do $body$
    declare colour text;
    begin
      foreach colour in array array['ink', 'violet', 'raspberry', 'coral', 'orange', 'yellow',
        'green', 'turquoise', 'sky', 'blue', 'lilac', 'pink'] loop
        update public.stories set cover_kind = 'drawn', cover_design = colour,
          cover_background = colour, cover_accent = 'ink'
        where id = '00000000-0000-4000-9000-000000000001';
      end loop;
    end
  $body$$test$,
  'a drawn cover can use each of the twelve colours as its design and background'
);

select lives_ok(
  $$update public.stories set cover_design = 'stripes', cover_background = 'turquoise',
      cover_accent = 'coral'
    where id = '00000000-0000-4000-9000-000000000001'$$,
  'a pattern can take any two of the twelve'
);

select throws_ok(
  $$update public.stories set cover_background = 'plum'
    where id = '00000000-0000-4000-9000-000000000001'$$,
  '23514',
  null,
  'a colour from before the new look is refused'
);

select throws_ok(
  $$update public.stories set cover_accent = 'tartan'
    where id = '00000000-0000-4000-9000-000000000001'$$,
  '23514',
  null,
  'an unknown colour is refused'
);

select throws_ok(
  $$update public.stories set cover_design = 'classic_the_raven'
    where id = '00000000-0000-4000-9000-000000000001'$$,
  '23514',
  null,
  'a painted classic''s design is refused: the backdrops are gone'
);

-- A story archived before the move: its drawn cover moves by the approved map on restore.
select is(
  (select draft ->> 'cover_design' || ' ' || (draft ->> 'cover_background') || ' '
            || (draft ->> 'cover_accent')
   from (select public.archived_story_as_draft(
     '{"slug": "old-one", "cover_kind": "drawn", "cover_design": "gold",
       "cover_background": "gold", "cover_accent": "linkblue"}'::jsonb) as draft) as restored),
  'yellow yellow blue',
  'an archived story''s old colours come back as the colours the map gives them'
);

select is(
  (select draft ->> 'cover_design'
   from (select public.archived_story_as_draft(
     '{"slug": "old-two", "cover_kind": "drawn", "cover_design": "dots",
       "cover_background": "sage", "cover_accent": "violet"}'::jsonb) as draft) as restored),
  'dots',
  'an archived pattern keeps its pattern'
);

select * from finish();
rollback;
