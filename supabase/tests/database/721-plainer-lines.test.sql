-- Database tests for the plainer lines on Write and Book clubs (S1-E11-120; migration
-- s1_e11_120_plainer_lines). What it proves: the new lines are live, the old ones are gone and the
-- card keeps its other parts. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

-- One text field of one block, as visitors see it today.
create function pg_temp.live_text(page_slug text, block_id text, language_code text, field_name text)
returns text language sql as $$
  select blocks.block -> language_code ->> field_name
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') as blocks (block)
  where pages.slug = page_slug and blocks.block ->> 'id' = block_id;
$$;

select is(pg_temp.live_text('write', 'write-hero', 'en', 'intro'),
  'Find the people who want to read them. Readers follow the story and leave notes on the lines they like.',
  'Write says in whole words what readers do');
select is(pg_temp.live_text('write', 'write-hero', 'sv', 'intro'),
  'Hitta dem som vill läsa. Läsarna följer berättelsen och kommenterar rader som de gillar.',
  'Write says the same in Swedish');
select is(split_part(pg_temp.live_text('book-clubs', 'book-clubs-cards', 'en', 'cards'), E'\n', 1),
  'A book club | One book, one thread for each chapter and a rule about spoilers. | list | Chapters 1 to 5 ; Chapters 6 to 10 | yellow',
  'the card about a book club has the new line and keeps its list and color');
select is(array_length(string_to_array(pg_temp.live_text('book-clubs', 'book-clubs-cards', 'en', 'cards'), E'\n'), 1),
  4, 'Book clubs still has four cards');

select * from finish();
rollback;
