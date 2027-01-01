/*
 * Migration: two plainer lines on the Write page and the Book clubs page (S1-E11-120; epic S1-E11).
 *
 * Why: Arthur (COPY), 28 Dec 2026: "note the lines that work" and "one thread a chapter, and a
 * spoiler rule" sound like shorthand. The new lines say the same in whole words.
 * What it does: a new version, from today, of two public pages:
 *   1. /c/write, the text under the title, in English and Swedish (Robin: the other eight languages
 *      already say it naturally);
 *   2. /c/book-clubs, the card "A book club", in English;
 *   3. the Romanian writing guide goals-conflict-and-stakes, which quotes a name from the Atlas. The
 *      names of the relationships lose their brackets in atlas.json (S1-E17-40; Robin, 31 Dec 2026),
 *      so the guide says „Prietenie cu” as the Atlas does.
 * What stays: only a line that is word for word the old one changes, so words that staff changed
 *   stay. The version before stays in the history. Running the file twice adds nothing.
 * The other two lines of the story are interface texts (auth.json and spaces.json).
 * What reads the result: landing_page() and published_guides() on the website.
 * Tested in: supabase/tests/database/721-plainer-lines.test.sql.
 */

-- One row is one phrase in one text field of one block, in one language.
create temporary table plainer_lines (
  page_slug text not null,
  block_id text not null,
  field_name text not null,
  language_code text not null,
  old_words text not null,
  new_words text not null
);

insert into plainer_lines (page_slug, block_id, field_name, language_code, old_words, new_words) values
  ('write', 'write-hero', 'intro', 'en',
   $t$Readers follow the story and note the lines that work.$t$,
   $t$Readers follow the story and leave notes on the lines they like.$t$),
  ('write', 'write-hero', 'intro', 'sv',
   $t$Läsarna följer berättelsen och kommenterar raderna som fungerar.$t$,
   $t$Läsarna följer berättelsen och kommenterar rader som de gillar.$t$),
  ('book-clubs', 'book-clubs-cards', 'cards', 'en',
   $t$One book, one thread a chapter, and a spoiler rule.$t$,
   $t$One book, one thread for each chapter and a rule about spoilers.$t$);

do $migration$
declare
  page record;
  change record;
  page_content jsonb;
  text_path text[];
  content_problems text[];
begin
  for page in
    select pages.id, pages.slug, live.content
    from public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.slug in ('write', 'book-clubs') and live.content is not null
  loop
    page_content := page.content;

    -- Step 1: the new words stand where the old ones stood, the rest of the text stays.
    for change in
      select plainer_lines.*, (blocks.position - 1)::text as block_place
      from plainer_lines
      join jsonb_array_elements(page.content -> 'blocks') with ordinality as blocks (block, position)
        on blocks.block ->> 'id' = plainer_lines.block_id
      where plainer_lines.page_slug = page.slug
    loop
      text_path := array['blocks', change.block_place, change.language_code, change.field_name];
      if strpos(page_content #>> text_path, change.old_words) > 0 then
        page_content := jsonb_set(page_content, text_path,
          to_jsonb(replace(page_content #>> text_path, change.old_words, change.new_words)));
      end if;
    end loop;

    -- Step 2: a new version from today, after the same checks as Publish in the editor.
    if page_content is distinct from page.content then
      content_problems := public.landing_page_problems('information', page_content);
      if cardinality(content_problems) > 0 then
        raise exception 'The page % has problems: %', page.slug, content_problems
          using errcode = 'check_violation';
      end if;
      insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
      values (page.id, page_content, 'published', public.romania_today(), clock_timestamp());
    end if;
  end loop;
end;
$migration$;

drop table plainer_lines;

-- The guide: a new version with the same first day, for the text visitors read now and for any text that
-- waits for its day. A text that staff changed or took down stays as it is (the same rule as S1-E11-116).
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, show_until, published_at)
select shown.content_kind, shown.entry_key, shown.market_code, shown.language_code,
  replace(shown.content::text, $t$„Prieten(ă) cu”$t$, $t$„Prietenie cu”$t$)::jsonb,
  'published', shown.show_from, shown.show_until, clock_timestamp()
from (
  -- The newest text of each first day, from the one that shows today on.
  select distinct on (versions.show_from) versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.entry_key = 'goals-conflict-and-stakes'
    and versions.language_code = 'ro' and versions.market_code is null and versions.status = 'published'
    and versions.show_from >= coalesce((
      select max(started.show_from) from public.cms_versions as started
      where started.content_kind = 'guide' and started.entry_key = 'goals-conflict-and-stakes'
        and started.language_code = 'ro' and started.market_code is null
        and started.status = 'published' and started.show_from <= public.romania_today()), '-infinity')
  order by versions.show_from, versions.published_at desc
) as shown
where shown.user_id is null and not shown.is_removal
  and strpos(shown.content::text, $t$„Prieten(ă) cu”$t$) > 0;
