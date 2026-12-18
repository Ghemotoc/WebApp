-- COPY-SKILLS-1: a skills review of the live public copy (Robert, 18 Dec 2026, 20:52 UTC, to the
-- coordinator: "do a pass using the skills that represent each thread"). Skills used: copywriter,
-- landing-page-builder, search-and-content-lead, brand-storyteller, plain-cause-and-effect.
--
-- What it changes, and why:
-- 1. /c/read, "Made for a short ride": two card bodies only repeated their titles ("Back at the
--    same line." / "It waits at the same line."). plain-cause-and-effect deletes a sentence that
--    repeats the one before; each body now adds what happens (the chapter opens at that line
--    tomorrow; a follow brings a notification for each new chapter). "your stop" loses its
--    possessive (UI copy rule: no possessives).
-- 2. /c/read, classics block: the body ("classics, complete, in their own language") repeated the
--    heading ("Free classics, in the language they were written in"). It now adds the fact that
--    backs "complete": each classic is checked word for word against its source (classics quality
--    rule, Robert, 30 Nov and 1 Dec 2026), as the classics page says.
-- Layouts, headings and every other field stay as they are; staff edits since stay too.
--
-- Who runs it: Supabase's GitHub integration when main changes. What it calls:
-- public.landing_page_live_version(), public.landing_page_problems(),
-- the same checks as Publish in the editor. Who reads the result: /c/read.

/*
 * pg_temp.lay_out_page: publishes, from today, a new version of one landing page made from its
 * live version with a few changes, so staff edits since LANDING-FIX-1a stay. A temporary
 * function, gone when the migration's session ends.
 * Inputs: the page's address after /c/ and the changes, in order, each one of:
 *   {"after": "<block id>", "block": {…}}    adds the block after that one (before the last
 *                                            block when staff removed it)
 *   {"replace": "<block id>", "block": {…}}  puts the block in that one's place (before the last
 *                                            block when staff removed it)
 *   {"drop": "<block id>"}                   removes the block, if it is still there
 *   {"merge": "<block id>", "fields": {…}}   lays the fields over the block ("kind", or the words
 *                                            of "en" and "ro"), if it is still there
 * It does nothing when the page doesn't exist or has no live version. A block the page already
 * holds word for word is not added again, and no version is added when one with exactly this
 * content already starts today, so running it twice adds nothing.
 * Errors: raises check_violation when the new content would not pass Publish in the editor.
 */
create function pg_temp.lay_out_page(page_slug text, changes jsonb)
returns void
language plpgsql
as $$
declare
  found_page_id uuid;
  page_content jsonb;
  blocks jsonb;
  change jsonb;
  target_id text;
  place integer;
  content_problems text[];
begin
  -- Step 1: the page and its live version; nothing to do without them.
  select pages.id, live.content into found_page_id, page_content
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = page_slug and live.id is not null;
  if found_page_id is null then
    return;
  end if;
  blocks := page_content -> 'blocks';
  -- Step 2: each change in order, finding its block by id (positions start at 0).
  for change in select value from jsonb_array_elements(changes) loop
    -- A block the page already holds, word for word, is not added again (a second run).
    if change ? 'block' and blocks @> jsonb_build_array(change -> 'block') then
      continue;
    end if;
    target_id := coalesce(change ->> 'after', change ->> 'replace', change ->> 'drop', change ->> 'merge');
    select (each_block.place - 1)::integer into place
    from jsonb_array_elements(blocks) with ordinality as each_block (value, place)
    where each_block.value ->> 'id' = target_id;
    if change ? 'after' or change ? 'replace' then
      -- A block staff removed: the new one goes before the page's last block (its call to action).
      if place is null then
        blocks := jsonb_insert(blocks, array[(jsonb_array_length(blocks) - 1)::text], change -> 'block');
      elsif change ? 'after' then
        blocks := jsonb_insert(blocks, array[place::text], change -> 'block', true);
      else
        blocks := jsonb_set(blocks, array[place::text], change -> 'block');
      end if;
    elsif place is not null and change ? 'drop' then
      blocks := blocks - place;
    elsif place is not null and change ? 'merge' then
      blocks := jsonb_set(blocks, array[place::text],
        (blocks -> place) || ((change -> 'fields') - 'en' - 'ro')
        || jsonb_build_object(
             'en', coalesce(blocks -> place -> 'en', '{}'::jsonb) || coalesce(change #> '{fields,en}', '{}'::jsonb),
             'ro', coalesce(blocks -> place -> 'ro', '{}'::jsonb) || coalesce(change #> '{fields,ro}', '{}'::jsonb)));
    end if;
  end loop;
  page_content := jsonb_set(page_content, '{blocks}', blocks);
  -- Step 3: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('information', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 4: one published version from today, unless it is already there.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  select found_page_id, page_content, 'published', public.romania_today(), clock_timestamp()
  where not exists (
    select 1 from public.landing_page_versions as versions
    where versions.page_id = found_page_id and versions.show_from = public.romania_today()
      and versions.content = page_content);
end;
$$;

-- Step 1: /c/read, the two repeating cards and the classics block (full card list, so staff see
-- the same four cards in the same order).
select pg_temp.lay_out_page('read', $json$[
 {
  "merge": "read-cards",
  "fields": {
   "en": {"entries": [
    {"title": "Back at the same line.", "body": "Close it at the stop. Open it tomorrow at that line."},
    {"title": "The next chapter is waiting.", "body": "Follow a story and get a notification for each new chapter."},
    {"title": "Something for every ride.", "body": "New chapters and {{classicsCount}} classics. Filter by genre or language."},
    {"title": "Easy on the eyes.", "body": "Night mode and bigger text, one tap."}
   ]},
   "ro": {"entries": [
    {"title": "Înapoi la același rând.", "body": "O închizi la stație. Mâine o deschizi la același rând."},
    {"title": "Următorul capitol te așteaptă.", "body": "Urmărești o poveste și primești o notificare la fiecare capitol nou."},
    {"title": "Ceva pentru fiecare drum.", "body": "Capitole noi și {{classicsCount}} clasici. Filtrezi după gen sau limbă."},
    {"title": "Ușor pentru ochi.", "body": "Modul de noapte și textul mai mare, la o atingere."}
   ]}
  }
 },
 {
  "merge": "read-classics",
  "fields": {
   "en": {"body": "{{classicsCount}} classics, each checked word for word against its source."},
   "ro": {"body": "{{classicsCount}} clasici, fiecare verificat cuvânt cu cuvânt cu sursa."}
  }
 }
]$json$::jsonb);

drop function pg_temp.lay_out_page(text, jsonb);
