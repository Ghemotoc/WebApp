-- Database tests for the plainer lines on Write and Book clubs (S1-E11-120; migration
-- s1_e11_120_plainer_lines). What it proves: the new lines are live, the old ones are gone, the
-- card keeps its other parts and the Romanian guide names a relationship as the Atlas does (S1-E17-40).
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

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

-- The Romanian guide that quotes a name from the Atlas (S1-E17-40).
select is((select count(*)::integer from public.cms_live_versions('guide') as live
  where live.entry_key = 'goals-conflict-and-stakes' and live.language_code = 'ro'
    and strpos(live.content::text, '„Prietenie cu”') > 0),
  1, 'the Romanian guide names the relationship as the Atlas does');
select is((select count(*)::integer from public.cms_live_versions('guide') as live
  where live.language_code = 'ro' and strpos(live.content::text, 'Prieten(ă)') > 0),
  0, 'no Romanian guide names it with brackets');

select * from finish();
rollback;
