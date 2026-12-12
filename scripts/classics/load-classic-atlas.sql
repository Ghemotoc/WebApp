-- load-classic-atlas.sql: defines pg_temp.load_classic_atlas(atlas), used to give a live classic
-- its public Story Atlas (Robert, 12 Dec 2026: "since they are plays, I want you to do the
-- relationship map and the story atlas and so on. Everything that you can. Character pages, etc.").
-- Who calls it: the "Load classics" workflow in ATLAS mode (.github/workflows/load-classics.yml),
-- through scripts/classics/build-atlas-sql.py, which writes this file at the top of every SQL part
-- followed by one call per atlas in content/classics/atlases/*.json.
-- What it calls next: nothing but plain inserts into the Atlas tables (S1-E17-01 to S1-E17-33):
-- story_characters, story_character_relationships, story_bible_sections, story_bible_entries,
-- story_events and story_plans.public_areas, read by get_public_story_plan().
--
-- Rules it follows:
-- - The book's text is never touched: no chapter is read or written except to find its id.
-- - A classic's Atlas belongs to the classics account (the story's owner), like the story.
-- - Running it twice is safe: the Atlas the loader made last time is replaced as a whole (a
--   classic's Atlas is written only by this loader, never by a member).
-- - Spoilers: an item with "from_chapter" (a chapter title) shows only to readers who reached that
--   chapter (show_from_chapter_id, S1-E17-33). Characters themselves are not spoilers (the cast
--   list opens every play), so they show to everyone; their first appearance is filled in.
-- - Ideas stay private: this never writes story ideas, and "ideas" is not a public area.
-- - Every load writes one audit row naming the owner account, so Staff › Audit log shows it.
create or replace function pg_temp.load_classic_atlas(atlas jsonb) returns text
language plpgsql as $atlas$
declare
  owner_id uuid;
  story public.stories;
  item jsonb;
  entry jsonb;
  section_id uuid;
  section_position integer := 0;
  names jsonb := '{}'::jsonb;
  saved_id uuid;
  event_number integer := 0;
  counts text;
begin
  -- Step 1: the owner account stands in as the staff member, as in load-classic.sql.
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if owner_id is null then
    raise exception 'No owner account was found in staff_roles; give your account the owner role first.';
  end if;
  -- Step 2: the classic, found by its author and title. A work not loaded yet is skipped.
  select stories.* into story from public.stories
  join public.classic_authors on classic_authors.id = stories.classic_author_id
  where classic_authors.name = atlas ->> 'author' and stories.title = atlas ->> 'title'
    and stories.deleted_at is null and stories.edition_of_story_id is null;
  if story.id is null then
    return (atlas ->> 'title') || ': not loaded, no Atlas saved';
  end if;
  -- Step 3: clear the Atlas the last run made (relationships first, then what they point to).
  delete from public.story_character_relationships where story_character_relationships.story_id = story.id;
  delete from public.story_characters where story_characters.story_id = story.id;
  delete from public.story_bible_entries where story_bible_entries.story_id = story.id;
  delete from public.story_bible_sections where story_bible_sections.story_id = story.id;
  delete from public.story_events where story_events.story_id = story.id;
  -- Step 4: the characters, each remembered by name for the relationships below.
  for item in select value from jsonb_array_elements(coalesce(atlas -> 'characters', '[]'::jsonb)) loop
    insert into public.story_characters (story_id, user_id, name, role, gender, sheet, public_sheet_parts,
      first_appearance_chapter_id, show_from_chapter_id)
    values (story.id, story.user_id, item ->> 'name', coalesce(item ->> 'role', 'supporting'), item ->> 'gender',
      coalesce(item -> 'sheet', '{}'::jsonb), array['basics', 'inside', 'in_the_story'],
      pg_temp.atlas_chapter(story.id, item ->> 'first_chapter'),
      pg_temp.atlas_chapter(story.id, item ->> 'from_chapter'))
    returning id into saved_id;
    names := names || jsonb_build_object(item ->> 'name', saved_id);
  end loop;
  -- Step 5: the relationships, between two characters named above.
  for item in select value from jsonb_array_elements(coalesce(atlas -> 'relationships', '[]'::jsonb)) loop
    if not names ? (item ->> 'from') or not names ? (item ->> 'to') then
      raise exception '%: a relationship names someone who is not in the cast (% -> %)',
        atlas ->> 'title', item ->> 'from', item ->> 'to';
    end if;
    insert into public.story_character_relationships (story_id, user_id, from_character_id, to_character_id,
      kind, custom_label, reverse_label, cousin_degree, cousin_removed, note, show_from_chapter_id)
    values (story.id, story.user_id, (names ->> (item ->> 'from'))::uuid, (names ->> (item ->> 'to'))::uuid,
      item ->> 'kind', coalesce(item ->> 'custom_label', ''), coalesce(item ->> 'reverse_label', ''),
      (item ->> 'cousin_degree')::smallint, (item ->> 'cousin_removed')::smallint,
      coalesce(item ->> 'note', ''), pg_temp.atlas_chapter(story.id, item ->> 'from_chapter'));
  end loop;
  -- Step 6: the story world (the bible): one section per preset, its entries in order.
  for item in select value from jsonb_array_elements(coalesce(atlas -> 'world', '[]'::jsonb)) loop
    section_position := section_position + 1;
    insert into public.story_bible_sections (story_id, user_id, preset, name, position)
    values (story.id, story.user_id, item ->> 'preset', coalesce(item ->> 'name', ''), section_position)
    returning id into section_id;
    for entry in select value from jsonb_array_elements(coalesce(item -> 'entries', '[]'::jsonb)) loop
      insert into public.story_bible_entries (story_id, user_id, section_id, title, tags, body, show_from_chapter_id)
      values (story.id, story.user_id, section_id, entry ->> 'title',
        coalesce(array(select jsonb_array_elements_text(entry -> 'tags')), '{}'), coalesce(entry ->> 'body', ''),
        pg_temp.atlas_chapter(story.id, entry ->> 'from_chapter'));
    end loop;
  end loop;
  -- Step 7: the timeline, one event per scene in the play's order; the scene is the date line.
  for item in select value from jsonb_array_elements(coalesce(atlas -> 'events', '[]'::jsonb)) loop
    event_number := event_number + 1;
    insert into public.story_events (story_id, user_id, title, display_date, sort_value, description, show_from_chapter_id)
    values (story.id, story.user_id, item ->> 'title', coalesce(item ->> 'date', item ->> 'chapter', ''), event_number,
      coalesce(item ->> 'description', ''), pg_temp.atlas_chapter(story.id, item ->> 'from_chapter'));
  end loop;
  -- Step 8: open the areas readers may see. Ideas are never among them.
  update public.story_plans
  set public_areas = array(select jsonb_array_elements_text(atlas -> 'public_areas')),
      added_areas = array['characters', 'relationships', 'world', 'storyline']
  where story_plans.story_id = story.id;
  -- Step 9: one audit row for the whole Atlas.
  counts := jsonb_array_length(coalesce(atlas -> 'characters', '[]'::jsonb)) || ' characters, '
    || jsonb_array_length(coalesce(atlas -> 'relationships', '[]'::jsonb)) || ' relationships, '
    || event_number || ' events';
  insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason)
  values (owner_id, 'classics.atlas_saved', 'stories', story.id::text, story.user_id,
    'Public Story Atlas for a classic (Robert, 12 Dec 2026): ' || counts);
  return (atlas ->> 'title') || ': Atlas saved (' || counts || ')';
end;
$atlas$;

-- pg_temp.atlas_chapter(story, title): the id of the story's live chapter with this title, or null
-- for no title. A title that matches no chapter stops the load, so a typo can't drop a spoiler guard.
create or replace function pg_temp.atlas_chapter(target_story_id uuid, chapter_title text) returns uuid
language plpgsql as $chapter$
declare
  found_id uuid;
begin
  if chapter_title is null or chapter_title = '' then
    return null;
  end if;
  select chapters.id into found_id from public.chapters
  where chapters.story_id = target_story_id and chapters.deleted_at is null
    and coalesce(chapters.published_title, chapters.draft_title) = chapter_title
  order by chapters.position limit 1;
  if found_id is null then
    raise exception 'No chapter called "%" in this story', chapter_title;
  end if;
  return found_id;
end;
$chapter$;
