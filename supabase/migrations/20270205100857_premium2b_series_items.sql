/*
 * Version: renumbered from 20270205100855 to 20270205100857 (30 Nov 2026): main briefly held two
 * migrations with version 20270205100855 (this one and popular_in_any_member_country), which broke
 * every database start and the staging deploy. This file never applied under the old number.
 * PREMIUM-2b: one Atlas shared by the books of a series (story PREMIUM-2, "Series with one shared
 * Atlas"; Robert, 30 Nov 2026; board E42 "A book's Atlas with series items"; spec
 * https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo). PREMIUM-2a made the series; 2c adds the
 * "What the books bring" step (E41) and 2d the reader's labels.
 *
 * How sharing works (a builder's reading, in the pull request):
 * - An item that belongs to the series has series_id set: characters, Story world entries and
 *   ideas. Its story_id stays the book it was made in, its "home" book, so every function that
 *   already checks story_id keeps working.
 * - A relationship belongs to the series when both its characters do; it then shows in every
 *   book that uses both.
 * - A book uses a series character or Story world entry when it is the item's home book or has a
 *   row in story_series_item_uses ("Add from the series"). A series idea shows in every book.
 * - Details that only make sense in one book stay with that book (spec, PREMIUM-2): a character's
 *   first appearance, the chapter readers must reach ("show from") and the place on the map. The
 *   home book keeps them on the item; any other book keeps them on its story_series_item_uses row.
 * - book_characters(), book_relationships(), book_bible_sections(), book_bible_entries() and
 *   book_ideas() give the rows "as seen in one book": the book's own items plus the series items
 *   it uses, with that book's details. The writer's and the reader's Atlas reads use them.
 * - Leaving a series gives the book a copy of every series item it used, so its reader pages never
 *   break (board E41); the series keeps its items for the other books.
 *
 * Premium (PREMIUM-1): moving an item into the series and "Add from the series" check
 * can_use_premium('atlas_series'). After a downgrade the series and its items stay and can still
 * be edited; only adding new series items stops (spec, PREMIUM-2).
 *
 * Who calls it: src/features/atlas/api/characters.ts, bible.ts, ideas.ts, readerView.ts and
 * series.ts. What it calls: can_use_premium() through require_series_premium(), plan_item_shows(),
 * is_moderated_away().
 */

-- ---------------------------------------------------------------------------------------------
-- 1. Which items belong to the series
-- ---------------------------------------------------------------------------------------------

alter table public.story_characters
  add column series_id uuid references public.story_series (id) on delete set null;
alter table public.story_character_relationships
  add column series_id uuid references public.story_series (id) on delete set null;
alter table public.story_bible_entries
  add column series_id uuid references public.story_series (id) on delete set null;
alter table public.story_ideas
  add column series_id uuid references public.story_series (id) on delete set null;

comment on column public.story_characters.series_id is
  'The series this character is shared by, or null when it belongs to its book only (PREMIUM-2b). story_id stays the book it was made in.';
comment on column public.story_character_relationships.series_id is
  'The series, when both characters belong to it; the relationship then shows in every book that uses both (PREMIUM-2b).';
comment on column public.story_bible_entries.series_id is
  'The series this Story world entry is shared by, or null when it belongs to its book only (PREMIUM-2b).';
comment on column public.story_ideas.series_id is
  'The series this idea is shared by; a series idea shows in every book of the series (PREMIUM-2b).';

create index story_characters_series_id on public.story_characters (series_id) where series_id is not null;
create index story_character_relationships_series_id on public.story_character_relationships (series_id) where series_id is not null;
create index story_bible_entries_series_id on public.story_bible_entries (series_id) where series_id is not null;
create index story_ideas_series_id on public.story_ideas (series_id) where series_id is not null;

-- ---------------------------------------------------------------------------------------------
-- 2. Which other books use a series item, and their own details for it
-- ---------------------------------------------------------------------------------------------

create table public.story_series_item_uses (
  id uuid primary key default gen_random_uuid(),
  series_id uuid not null references public.story_series (id) on delete cascade,
  -- The book that uses the item; never the item's home book, which keeps its details on the item.
  story_id uuid not null references public.stories (id) on delete cascade,
  user_id uuid not null references public.profiles (id),
  -- character and entry: the book uses the item ("Add from the series"). relationship: the row
  -- only holds this book's "show from" chapter, because a series relationship shows in every book
  -- that uses both its characters.
  item_kind text not null check (item_kind in ('character', 'entry', 'relationship')),
  item_id uuid not null,
  first_appearance_chapter_id uuid references public.chapters (id) on delete set null,
  show_from_chapter_id uuid references public.chapters (id) on delete set null,
  map_x smallint,
  map_y smallint,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint story_series_item_uses_one_per_book unique (story_id, item_kind, item_id),
  -- The same bounds as story_characters' map place.
  constraint story_series_item_uses_map_place check (
    (map_x is null and map_y is null)
    or (map_x between 0 and 4000 and map_y between 0 and 4000))
);

comment on table public.story_series_item_uses is
  'kind: user_action. Which series characters and Story world entries a book uses besides its own, and that book''s own details for them: first appearance, "show from" chapter and map place (PREMIUM-2b).';

create index story_series_item_uses_user_id on public.story_series_item_uses (user_id);
create index story_series_item_uses_series_id on public.story_series_item_uses (series_id);
create index story_series_item_uses_item on public.story_series_item_uses (item_kind, item_id);
create index story_series_item_uses_first_appearance on public.story_series_item_uses (first_appearance_chapter_id);
create index story_series_item_uses_show_from on public.story_series_item_uses (show_from_chapter_id);

create trigger story_series_item_uses_set_updated_at
  before update on public.story_series_item_uses
  for each row execute function public.set_updated_at();
create trigger story_series_item_uses_refuse_user_id_change
  before update on public.story_series_item_uses
  for each row execute function public.refuse_user_id_change('user_id');

alter table public.story_series_item_uses enable row level security;

-- Allows: the writer, reading which series items their own books use (also for Download my data).
-- Why: it is their own choice. Writes go only through use_series_item() and the per-book detail
-- functions below; readers see the result only through the reader Atlas functions.
create policy story_series_item_uses_select_own on public.story_series_item_uses
  for select to authenticated
  using (user_id = (select auth.uid()));

grant select on public.story_series_item_uses to authenticated;

/*
 * forget_series_item_uses(): when a character, entry or relationship is deleted, the books that
 * used it forget it too (item_id has no foreign key because it points at three tables).
 * Fits in: an after delete trigger on each of the three tables.
 */
create function public.forget_series_item_uses()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.story_series_item_uses where item_id = old.id;
  return old;
end;
$$;

comment on function public.forget_series_item_uses() is
  'Trigger: a deleted series character, entry or relationship leaves no use rows behind (PREMIUM-2b).';
revoke execute on function public.forget_series_item_uses() from public, anon, authenticated;

create trigger story_characters_forget_series_uses
  after delete on public.story_characters
  for each row execute function public.forget_series_item_uses();
create trigger story_bible_entries_forget_series_uses
  after delete on public.story_bible_entries
  for each row execute function public.forget_series_item_uses();
create trigger story_character_relationships_forget_series_uses
  after delete on public.story_character_relationships
  for each row execute function public.forget_series_item_uses();

-- PREMIUM-2a's trigger on story_series was made without the column to protect, so it compared
-- nothing; it now protects user_id like every other table (architecture 1.6).
drop trigger story_series_refuse_user_id_change on public.story_series;
create trigger story_series_refuse_user_id_change
  before update on public.story_series
  for each row execute function public.refuse_user_id_change('user_id');

-- ---------------------------------------------------------------------------------------------
-- 3. The rows as one book sees them
-- ---------------------------------------------------------------------------------------------

/*
 * book_series_id(target_story_id): the series a book is in, or null.
 * Fits in: every helper below.
 */
create function public.book_series_id(target_story_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select books.series_id from public.story_series_stories as books where books.story_id = target_story_id;
$$;

comment on function public.book_series_id(uuid) is 'Internal: the series a book is in, or null (PREMIUM-2b).';
revoke execute on function public.book_series_id(uuid) from public, anon, authenticated;

/*
 * book_characters(target_story_id): the characters one book shows, as that book sees them.
 * Input: the book's story ID. Returns: story_characters rows: the book's own (series ones made
 * here included, as they are), then the series characters made in another book that this book
 * uses, each with story_id set to this book and this book's first appearance, "show from" chapter
 * and map place. Fits in: story_cast(), the reader Atlas and the Atlas download.
 */
create function public.book_characters(target_story_id uuid)
returns setof public.story_characters
language sql
stable
security definer
set search_path = ''
as $$
  -- The book's own characters.
  select characters.* from public.story_characters as characters
  where characters.story_id = target_story_id
  union all
  -- Series characters from another book, with this book's own details laid over them.
  select seen.*
  from public.story_series_item_uses as uses
  join public.story_characters as characters
    on characters.id = uses.item_id and characters.series_id = uses.series_id
  cross join lateral jsonb_populate_record(characters, jsonb_build_object(
      'story_id', target_story_id,
      'first_appearance_chapter_id', uses.first_appearance_chapter_id,
      'show_from_chapter_id', uses.show_from_chapter_id,
      'map_x', uses.map_x, 'map_y', uses.map_y)) as seen
  where uses.story_id = target_story_id and uses.item_kind = 'character'
    and characters.story_id <> target_story_id;
$$;

comment on function public.book_characters(uuid) is
  'Internal: a book''s characters as it sees them, its own and the series ones it uses, with its own details (PREMIUM-2b).';
revoke execute on function public.book_characters(uuid) from public, anon, authenticated;

/*
 * book_relationships(target_story_id): the relationships one book shows.
 * Returns: the book's own relationships that don't belong to the series, then every series
 * relationship whose two characters this book shows, with story_id set to this book and its
 * "show from" chapter (the home book's on the row, any other book's on its use row).
 */
create function public.book_relationships(target_story_id uuid)
returns setof public.story_character_relationships
language sql
stable
security definer
set search_path = ''
as $$
  -- The book's own relationships.
  select links.* from public.story_character_relationships as links
  where links.story_id = target_story_id and links.series_id is null
  union all
  -- The series' relationships between two characters this book shows.
  select seen.*
  from public.story_character_relationships as links
  left join public.story_series_item_uses as uses
    on uses.story_id = target_story_id and uses.item_kind = 'relationship' and uses.item_id = links.id
  cross join lateral jsonb_populate_record(links, jsonb_build_object(
      'story_id', target_story_id,
      'show_from_chapter_id', case when links.story_id = target_story_id
        then links.show_from_chapter_id else uses.show_from_chapter_id end)) as seen
  where links.series_id = public.book_series_id(target_story_id)
    and links.from_character_id in (select shown.id from public.book_characters(target_story_id) as shown)
    and links.to_character_id in (select shown.id from public.book_characters(target_story_id) as shown);
$$;

comment on function public.book_relationships(uuid) is
  'Internal: a book''s relationships, its own and the series ones between characters it shows (PREMIUM-2b).';
revoke execute on function public.book_relationships(uuid) from public, anon, authenticated;

/*
 * matching_bible_section(target_story_id, other_section_id): the book's own Story world section
 * that matches a section of another book: the same preset ("Places") or the same name.
 * Returns: the section ID, or null when the book has none like it.
 */
create function public.matching_bible_section(target_story_id uuid, other_section_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select own.id from public.story_bible_sections as own
  join public.story_bible_sections as other on other.id = other_section_id
  where own.story_id = target_story_id
    and ((own.preset is not null and own.preset = other.preset)
      or lower(btrim(own.name)) = lower(btrim(other.name)))
  order by (own.preset is not distinct from other.preset) desc, own.position
  limit 1;
$$;

comment on function public.matching_bible_section(uuid, uuid) is
  'Internal: a book''s Story world section like another book''s (same preset or name), so a series entry files under it (PREMIUM-2b).';
revoke execute on function public.matching_bible_section(uuid, uuid) from public, anon, authenticated;

/*
 * book_bible_entries(target_story_id): the Story world entries one book shows: its own, then the
 * series entries from another book it uses, filed under this book's matching section when it has
 * one, with story_id set to this book and its own "show from" chapter.
 */
create function public.book_bible_entries(target_story_id uuid)
returns setof public.story_bible_entries
language sql
stable
security definer
set search_path = ''
as $$
  -- The book's own entries.
  select entries.* from public.story_bible_entries as entries
  where entries.story_id = target_story_id
  union all
  -- Series entries from another book, filed under this book's own section where one matches.
  select seen.*
  from public.story_series_item_uses as uses
  join public.story_bible_entries as entries
    on entries.id = uses.item_id and entries.series_id = uses.series_id
  cross join lateral jsonb_populate_record(entries, jsonb_build_object(
      'story_id', target_story_id,
      'show_from_chapter_id', uses.show_from_chapter_id,
      'section_id', coalesce(public.matching_bible_section(target_story_id, entries.section_id),
                             entries.section_id))) as seen
  where uses.story_id = target_story_id and uses.item_kind = 'entry'
    and entries.story_id <> target_story_id;
$$;

comment on function public.book_bible_entries(uuid) is
  'Internal: a book''s Story world entries, its own and the series ones it uses (PREMIUM-2b).';
revoke execute on function public.book_bible_entries(uuid) from public, anon, authenticated;

/*
 * book_bible_sections(target_story_id): the book's own Story world sections, then any section of
 * another book that holds a series entry this book uses and has no match here, so that entry
 * still has a heading.
 */
create function public.book_bible_sections(target_story_id uuid)
returns setof public.story_bible_sections
language sql
stable
security definer
set search_path = ''
as $$
  select sections.* from public.story_bible_sections as sections
  where sections.story_id = target_story_id
  union all
  select seen.*
  from public.story_bible_sections as sections
  cross join lateral jsonb_populate_record(sections, jsonb_build_object('story_id', target_story_id)) as seen
  where sections.story_id <> target_story_id
    and sections.id in (select shown.section_id from public.book_bible_entries(target_story_id) as shown);
$$;

comment on function public.book_bible_sections(uuid) is
  'Internal: a book''s Story world sections, with the headings its series entries need (PREMIUM-2b).';
revoke execute on function public.book_bible_sections(uuid) from public, anon, authenticated;

/*
 * book_ideas(target_story_id): the book's own ideas, then the series' ideas made in its other
 * books, with story_id set to this book.
 */
create function public.book_ideas(target_story_id uuid)
returns setof public.story_ideas
language sql
stable
security definer
set search_path = ''
as $$
  select ideas.* from public.story_ideas as ideas
  where ideas.story_id = target_story_id
  union all
  select seen.*
  from public.story_ideas as ideas
  cross join lateral jsonb_populate_record(ideas, jsonb_build_object('story_id', target_story_id)) as seen
  where ideas.series_id = public.book_series_id(target_story_id)
    and ideas.story_id <> target_story_id;
$$;

comment on function public.book_ideas(uuid) is
  'Internal: a book''s ideas, its own and the series'' ones (PREMIUM-2b).';
revoke execute on function public.book_ideas(uuid) from public, anon, authenticated;

/*
 * series_item_book_count(item_kind, item_id): how many books use a series character or entry:
 * its home book plus every book with a use row ("Shared with 2 books", board E42).
 * Returns: 0 for an item that doesn't belong to a series.
 */
create function public.series_item_book_count(item_kind text, item_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when coalesce((select characters.series_id from public.story_characters as characters
                   where characters.id = item_id and item_kind = 'character'),
                  (select entries.series_id from public.story_bible_entries as entries
                   where entries.id = item_id and item_kind = 'entry')) is null then 0
    else 1 + (select count(*)::integer from public.story_series_item_uses as uses
              where uses.item_kind = series_item_book_count.item_kind
                and uses.item_id = series_item_book_count.item_id)
  end;
$$;

comment on function public.series_item_book_count(text, uuid) is
  'Internal: how many books use a series character or entry, for "Shared with N books" (PREMIUM-2b).';
revoke execute on function public.series_item_book_count(text, uuid) from public, anon, authenticated;

/*
 * book_series_json(target_story_id): the series a book is in, for the writer's Atlas pages, or
 * null. Returns: { slug, name, book_count }.
 */
create function public.book_series_json(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('slug', series.slug, 'name', series.name,
      'book_count', (select count(*) from public.story_series_stories as books
                     join public.stories on stories.id = books.story_id and stories.deleted_at is null
                     where books.series_id = series.id))
  from public.story_series as series
  where series.id = public.book_series_id(target_story_id);
$$;

comment on function public.book_series_json(uuid) is
  'Internal: the series a book is in, for the writer''s Atlas pages (PREMIUM-2b).';
revoke execute on function public.book_series_json(uuid) from public, anon, authenticated;

/*
 * series_item_json(item_kind, item_id, item_series_id): the two facts every writer's list shows
 * beside a series item (board E42): from_series, and shared_with, how many books use it.
 */
create function public.series_item_json(item_kind text, item_id uuid, item_series_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('from_series', item_series_id is not null,
    'shared_with', case when item_series_id is null then 0
                        else public.series_item_book_count(item_kind, item_id) end);
$$;

comment on function public.series_item_json(text, uuid, uuid) is
  'Internal: "From the series" and "Shared with N books" for one item of a writer''s list (PREMIUM-2b).';
revoke execute on function public.series_item_json(text, uuid, uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------
-- 4. The writer's Atlas reads, now for one book with its series items
-- ---------------------------------------------------------------------------------------------

/*
 * story_cast(story_slug): the cast of one of the caller's stories (S1-E17-08 to S1-E17-16; CALM-9,
 * E25), now with the series characters and relationships the book uses (PREMIUM-2b).
 * Input: the story's address. Returns: { outcome, story, series, characters, fields, chapters,
 * relationships, relationship_colours }; each character and relationship says from_series, and
 * a character how many books share it. Raises insufficient_privilege when signed out.
 * Fits in: the Characters, Relationships and family tree pages (src/features/atlas/api/characters.ts).
 */
create or replace function public.story_cast(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target_story_id uuid;
begin
  -- Step 1: a signed-in writer and their own live story.
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your characters.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;

  -- Step 2: the characters the book shows (its own and the series' it uses), the writer's own
  -- fields with their places, the chapters to pick from, the relationships between the
  -- characters, with their notes (the writer's own), and the relationship colours.
  return (select jsonb_build_object(
    'outcome', 'ok',
    'story', jsonb_build_object('id', stories.id, 'slug', stories.slug, 'title', stories.title),
    'series', public.book_series_json(stories.id),
    'characters', coalesce((
      select jsonb_agg(public.character_json(cast_member)
          || public.series_item_json('character', cast_member.id, cast_member.series_id)
        order by lower(cast_member.name), cast_member.created_at)
      from public.book_characters(stories.id) as cast_member), '[]'::jsonb),
    'fields', coalesce((
      select jsonb_agg(jsonb_build_object('id', fields.id, 'name', fields.name, 'position', fields.position,
          'is_hidden', fields.hidden_at is not null,
          'sheet_group', fields.sheet_group, 'own_group', fields.own_group)
        order by fields.position, fields.created_at)
      from public.story_character_fields as fields where fields.story_id = stories.id), '[]'::jsonb),
    'chapters', coalesce((
      select jsonb_agg(jsonb_build_object('code', chapters.code, 'position', chapters.position,
          'title', chapters.draft_title) order by chapters.position)
      from public.chapters where chapters.story_id = stories.id and chapters.deleted_at is null), '[]'::jsonb),
    'relationships', coalesce((
      select jsonb_agg(public.relationship_json(links, true)
          || jsonb_build_object('from_series', links.series_id is not null)
        order by links.created_at)
      from public.book_relationships(stories.id) as links), '[]'::jsonb),
    'relationship_colours', coalesce((
      select story_plans.relationship_colours from public.story_plans
      where story_plans.story_id = stories.id), '{}'::jsonb))
    from public.stories where stories.id = target_story_id);
end;
$$;

comment on function public.story_cast(text) is
  'The cast of one of the caller''s stories: its characters and the series'' ones it uses, custom fields, chapters, relationships and relationship colours (S1-E17-08 to S1-E17-16; CALM-9, E25; PREMIUM-2b).';

/*
 * story_bible(story_slug): one of the caller's story bibles (S1-E17-17, S1-E17-18), now with the
 * series entries the book uses (PREMIUM-2b).
 * Returns: { outcome, story, series, sections, entries }; each entry says from_series and how many
 * books share it. Fits in: the Story world page (src/features/atlas/api/bible.ts).
 */
create or replace function public.story_bible(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target_story_id uuid;
begin
  -- Step 1: a signed-in writer and their own live story.
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your story bible.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the sections in order and every entry the book shows.
  return (select jsonb_build_object(
    'outcome', 'ok',
    'story', jsonb_build_object('id', stories.id, 'slug', stories.slug, 'title', stories.title),
    'series', public.book_series_json(stories.id),
    'sections', coalesce((
      select jsonb_agg(jsonb_build_object('id', sections.id, 'preset', sections.preset,
          'name', sections.name, 'position', sections.position) order by sections.position)
      from public.book_bible_sections(stories.id) as sections), '[]'::jsonb),
    'entries', coalesce((
      select jsonb_agg(jsonb_build_object('id', entries.id, 'section_id', entries.section_id,
          'title', entries.title, 'tags', to_jsonb(entries.tags), 'body', entries.body,
          'updated_at', entries.updated_at)
          || public.series_item_json('entry', entries.id, entries.series_id)
        order by lower(entries.title), entries.created_at)
      from public.book_bible_entries(stories.id) as entries), '[]'::jsonb))
    from public.stories where stories.id = target_story_id);
end;
$$;

comment on function public.story_bible(text) is
  'One of the caller''s story bibles: its sections and entries, the series'' ones it uses included (S1-E17-17, S1-E17-18; PREMIUM-2b).';

/*
 * story_ideas(story_slug): the caller's questions, ideas, to-dos and decisions on one story,
 * newest first (S1-E17-27), with the series' ideas (PREMIUM-2b).
 * Returns: { outcome, title, series, items }; each item says from_series.
 */
create or replace function public.story_ideas(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target_story_id uuid;
begin
  -- Step 1: a signed-in writer and their own planned story.
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your notes.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_planned_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the book's ideas and the series', newest first.
  return jsonb_build_object(
    'outcome', 'ok',
    'title', (select stories.title from public.stories where stories.id = target_story_id),
    'series', public.book_series_json(target_story_id),
    'items', coalesce((select jsonb_agg(jsonb_build_object('id', ideas.id, 'kind', ideas.kind,
        'body', ideas.body, 'outcome', ideas.outcome, 'done_at', ideas.done_at,
        'created_at', ideas.created_at, 'from_series', ideas.series_id is not null)
        order by ideas.created_at desc, ideas.id)
      from public.book_ideas(target_story_id) as ideas), '[]'::jsonb));
end;
$$;

comment on function public.story_ideas(text) is
  'The caller''s questions, ideas, to-dos and decisions on one story, the series'' ones included, newest first (S1-E17-27; PREMIUM-2b).';

-- ---------------------------------------------------------------------------------------------
-- 5. Every other read of one book's Atlas now uses the book's view (PREMIUM-2b): search and
--    [[links]], At a glance, the Atlas download and the reader Atlas. Each is the function as it
--    was, with its reads of the item tables swapped for book_characters() and the like.
-- ---------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION "public"."story_search_texts"("target_story_id" "uuid") RETURNS TABLE("kind" "text", "ref" "text", "title" "text", "chapter" "text", "haystack" "text")
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  -- Characters: the name, every sheet field and the writer's own fields (S1-E17-30).
  select 'character', cast_member.id::text, cast_member.name, null::text,
    concat_ws(' ', cast_member.name, public.jsonb_values_text(cast_member.sheet),
      public.jsonb_values_text(cast_member.custom_values))
  from public.book_characters(target_story_id) as cast_member
  union all
  -- Bible entries: the title, the tags and the text.
  select 'entry', entries.id::text, entries.title, null,
    concat_ws(' ', entries.title, array_to_string(entries.tags, ' '), entries.body)
  from public.book_bible_entries(target_story_id) as entries
  union all
  -- Chapters: the title and the manuscript, then the plan's place, date and summary.
  select 'chapter', chapters.code, chapters.draft_title, null,
    concat_ws(' ', chapters.draft_title, chapters.draft_body, plans.location, plans.world_date,
      plans.summary)
  from public.chapters
  left join public.chapter_plans as plans on plans.chapter_id = chapters.id
  where chapters.story_id = target_story_id and chapters.deleted_at is null
  union all
  -- Scenes: the title and summary, with their chapter so the result opens it.
  select 'scene', scenes.id::text, scenes.title, chapters.code,
    concat_ws(' ', scenes.title, scenes.summary)
  from public.chapter_scenes as scenes
  join public.chapters on chapters.id = scenes.chapter_id
  where scenes.story_id = target_story_id and chapters.deleted_at is null
  union all
  -- Questions and ideas: the line and its outcome.
  select 'idea', ideas.id::text, ideas.body, null, concat_ws(' ', ideas.body, ideas.outcome)
  from public.book_ideas(target_story_id) as ideas
  union all
  -- Timeline events: the title, the date as shown and the description.
  select 'event', events.id::text, events.title, null,
    concat_ws(' ', events.title, events.display_date, events.description)
  from public.story_events as events where events.story_id = target_story_id
  union all
  -- Marketing notes: one result per field, named by the field.
  select 'marketing', notes.key, notes.key, null, notes.value
  from public.story_marketing as marketing,
    jsonb_each_text(to_jsonb(marketing)
      - array['story_id', 'user_id', 'created_at', 'updated_at', 'own_details']) as notes
  where marketing.story_id = target_story_id
  union all
  -- The writer's own marketing details (GAPS-2b): one result each, named by the detail's name;
  -- the ref is "detail-<id>", the detail's place on the Marketing page.
  select 'marketing', 'detail-' || (detail ->> 'id'), detail ->> 'name', null,
    concat_ws(' ', detail ->> 'name', detail ->> 'text')
  from public.story_marketing as marketing, jsonb_array_elements(marketing.own_details) as detail
  where marketing.story_id = target_story_id;
$$;

CREATE OR REPLACE FUNCTION "public"."story_link_targets"("story_slug" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  target_story_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your story.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_planned_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  return jsonb_build_object('outcome', 'ok', 'targets', coalesce((
    select jsonb_agg(targets.target order by targets.kind_place, targets.title)
    from (
      select 1 as kind_place, cast_member.name as title, jsonb_build_object('kind', 'character',
          'ref', cast_member.id, 'title', cast_member.name,
          'names', to_jsonb(public.character_link_names(cast_member))) as target
      from public.book_characters(target_story_id) as cast_member
      union all
      select 2, entries.title, jsonb_build_object('kind', 'entry', 'ref', entries.id,
          'title', entries.title, 'names', jsonb_build_array(btrim(entries.title)))
      from public.book_bible_entries(target_story_id) as entries
      union all
      -- A chapter without a title can't be named, so it can't be linked.
      select 3, chapters.draft_title, jsonb_build_object('kind', 'chapter', 'ref', chapters.code,
          'title', chapters.draft_title, 'names', jsonb_build_array(btrim(chapters.draft_title)))
      from public.chapters
      where chapters.story_id = target_story_id and chapters.deleted_at is null
        and btrim(chapters.draft_title) <> ''
    ) as targets
  ), '[]'::jsonb));
end;
$$;

CREATE OR REPLACE FUNCTION "public"."story_plan"("story_slug" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
  result jsonb;
begin
  -- Step 1: a signed-in writer and their own live story.
  if caller_id is null then
    raise exception 'Sign in to see your plan.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;

  -- Step 2: the story's own fields and the plan's, never the user ID (rule 15).
  select jsonb_build_object(
    'outcome', 'ok',
    'story', jsonb_build_object(
      'slug', stories.slug, 'title', stories.title, 'blurb', stories.blurb,
      'category_slug', categories.slug, 'rating', stories.rating,
      'first_published_at', stories.first_published_at
    ),
    'plan', jsonb_build_object(
      'logline', plans.logline, 'series_name', plans.series_name, 'word_target', plans.word_target,
      'writing_status', plans.writing_status, 'publishing_route', plans.publishing_route,
      'linked_project_label', plans.linked_project_label, 'linked_project_url', plans.linked_project_url,
      'updated_at', plans.updated_at
    ),
    'acts', coalesce((
      select jsonb_agg(jsonb_build_object('position', acts.position, 'name', acts.name) order by acts.position)
      from public.story_plan_acts as acts where acts.story_id = stories.id
    ), '[]'::jsonb),
    'chapters', public.story_plan_chapters(stories.id),
    -- Step 3: the cast count and the five characters edited last, with role and line (G10a).
    'cast', jsonb_build_object(
      'count', (select count(*) from public.book_characters(stories.id)),
      'recent', coalesce((
        select jsonb_agg(jsonb_build_object(
                           'id', recent.id, 'name', recent.name, 'role', recent.role,
                           'summary', coalesce(recent.sheet ->> 'summary', ''),
                           'updated_at', recent.updated_at)
                         order by recent.updated_at desc)
        from (select story_characters.id, story_characters.name, story_characters.role,
                     story_characters.sheet, story_characters.updated_at
              from public.book_characters(stories.id) as story_characters
              order by story_characters.updated_at desc limit 5) as recent
      ), '[]'::jsonb))
  )
  into result
  from public.stories
  join public.story_plans as plans on plans.story_id = stories.id
  join public.categories on categories.id = stories.category_id
  where stories.id = target_story_id;
  return result;
end;
$$;

CREATE OR REPLACE FUNCTION "public"."atlas_download_story_rows"("target_story_id" "uuid") RETURNS "jsonb"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select jsonb_build_object(
    'story_plans', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_plans as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_plan_acts', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_plan_acts as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_characters', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.book_characters(target_story_id) as rows), '[]'::jsonb),
    'story_character_fields', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_character_fields as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_character_relationships', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.book_relationships(target_story_id) as rows), '[]'::jsonb),
    'story_bible_sections', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.book_bible_sections(target_story_id) as rows), '[]'::jsonb),
    'story_bible_entries', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.book_bible_entries(target_story_id) as rows), '[]'::jsonb),
    'story_events', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_events as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'chapter_plans', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.chapter_plans as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'chapter_plan_characters', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.chapter_plan_characters as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'chapter_scenes', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.chapter_scenes as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_ideas', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.book_ideas(target_story_id) as rows), '[]'::jsonb),
    'story_marketing', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_marketing as rows where rows.story_id = target_story_id), '[]'::jsonb),
    -- Chapter names only: the plan prints "Chapter 3: The storm", never the chapter's text.
    'chapters', coalesce((select jsonb_agg(jsonb_build_object('id', chapters.id,
        'story_id', chapters.story_id, 'position', chapters.position,
        'draft_title', chapters.draft_title, 'deleted_at', chapters.deleted_at))
      from public.chapters where chapters.story_id = target_story_id
        and chapters.deleted_at is null), '[]'::jsonb));
$$;

CREATE OR REPLACE FUNCTION "public"."atlas_download"("story_slug" "text", "whole_series" boolean) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  target_story_id uuid;
  target_series public.story_series;
begin
  -- Step 1: a signed-in writer, their own live story, and the premium check (PREMIUM-1).
  if (select auth.uid()) is null then
    raise exception 'Sign in to download your Atlas.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  if not public.can_use_premium('atlas_pdf') then
    raise exception 'Downloading the Atlas is part of premium.'
      using errcode = 'insufficient_privilege', hint = 'premium';
  end if;

  -- Step 2: the story's series, when the writer asked for the whole series and it has one.
  if coalesce(whole_series, false) then
    select series.* into target_series from public.story_series as series
    join public.story_series_stories as books on books.series_id = series.id
    where books.story_id = target_story_id and series.user_id = (select auth.uid());
  end if;

  -- Step 3: the books, in the series' order or the one book, each with its rows and the states
  -- of its characters' pictures (only a picture that passed the picture check is drawn).
  return jsonb_build_object(
    'outcome', 'ok',
    'series', case when target_series.id is null then null
      else jsonb_build_object('name', target_series.name, 'slug', target_series.slug) end,
    'books', coalesce((
      select jsonb_agg(jsonb_build_object(
          'id', stories.id, 'slug', stories.slug, 'title', stories.title,
          'language_code', stories.language_code,
          'tables', public.atlas_download_story_rows(stories.id),
          'pictures', coalesce((select jsonb_object_agg(characters.id,
              public.picture_state_json(picture_checks))
            from public.book_characters(stories.id) as characters
            join public.picture_checks on picture_checks.id = characters.picture_id
              and picture_checks.deleted_at is null
            ), '{}'::jsonb))
        order by book_order.position)
      from public.stories
      join (
        select books.story_id, books.position from public.story_series_stories as books
        where books.series_id = target_series.id
        union all
        select target_story_id, 1 where target_series.id is null
      ) as book_order on book_order.story_id = stories.id
      where stories.user_id = (select auth.uid()) and stories.deleted_at is null), '[]'::jsonb));
end;
$$;

CREATE OR REPLACE FUNCTION "public"."public_plan_characters"("target_story_id" "uuid", "areas" "text"[], "as_preview" boolean) RETURNS "jsonb"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select coalesce(jsonb_agg(public.public_character_json(characters, 'characters' = any (areas), as_preview)
      order by lower(characters.name), characters.created_at), '[]'::jsonb)
  from public.book_characters(target_story_id) as characters
  where areas && array['characters', 'relationship_map', 'family_tree']
    and public.plan_item_shows(characters.id, characters.is_private, characters.show_from_chapter_id, as_preview);
$$;

CREATE OR REPLACE FUNCTION "public"."public_plan_relationships"("target_story_id" "uuid", "areas" "text"[], "as_preview" boolean) RETURNS "jsonb"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select coalesce(jsonb_agg(public.relationship_json(links, false)
        || jsonb_build_object('show_from', public.plan_guard_json(links.show_from_chapter_id, as_preview))
      order by links.created_at, links.id), '[]'::jsonb)
  from public.book_relationships(target_story_id) as links
  join public.book_characters(target_story_id) as from_character on from_character.id = links.from_character_id
  join public.book_characters(target_story_id) as to_character on to_character.id = links.to_character_id
  where areas && array['relationship_map', 'family_tree']
    and public.plan_item_shows(links.id, links.is_private, links.show_from_chapter_id, as_preview)
    and public.plan_item_shows(from_character.id, from_character.is_private, from_character.show_from_chapter_id, as_preview)
    and public.plan_item_shows(to_character.id, to_character.is_private, to_character.show_from_chapter_id, as_preview);
$$;

CREATE OR REPLACE FUNCTION "public"."public_plan_bible"("target_story_id" "uuid", "areas" "text"[], "as_preview" boolean) RETURNS "jsonb"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select coalesce(jsonb_agg(section_json order by section_position), '[]'::jsonb) from (
    select sections.position as section_position,
      jsonb_build_object('id', sections.id, 'preset', sections.preset, 'name', sections.name,
        'entries', jsonb_agg(jsonb_build_object('id', entries.id, 'title', entries.title,
            'tags', to_jsonb(entries.tags), 'body', entries.body,
            'show_from', public.plan_guard_json(entries.show_from_chapter_id, as_preview))
          order by lower(entries.title), entries.created_at)) as section_json
    from public.book_bible_sections(target_story_id) as sections
    join public.book_bible_entries(target_story_id) as entries on entries.section_id = sections.id
    where 'bible' = any (areas)
      and public.plan_item_shows(sections.id, sections.is_private, null, as_preview)
      and public.plan_item_shows(entries.id, entries.is_private, entries.show_from_chapter_id, as_preview)
    -- A section from the book's view has no key, so every column it shows is grouped on.
    group by sections.id, sections.position, sections.preset, sections.name) as shown_sections;
$$;

/*
 * character_of_story(target_story_id, character_id): a character this story shows, its own or a
 * series character it uses (PREMIUM-2b), so a chapter plan can name a series character as its
 * point of view or as present. Returns: the ID, or null for an empty one. Raises check_violation
 * (other_story) for a character the story doesn't show.
 */
create or replace function public.character_of_story(target_story_id uuid, character_id text)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  found_id uuid;
begin
  if coalesce(character_id, '') = '' then
    return null;
  end if;
  select shown.id into found_id from public.book_characters(target_story_id) as shown
  where shown.id::text = character_id;
  if found_id is null then
    raise exception 'That character isn''t in this story.' using errcode = 'check_violation', hint = 'other_story';
  end if;
  return found_id;
end;
$$;

-- ---------------------------------------------------------------------------------------------
-- 6. Details that stay with each book
-- ---------------------------------------------------------------------------------------------

/*
 * atlas_book_for(in_story_slug, home_story_id): the book a change is made from. With no address
 * it is the item's home book; otherwise it is the caller's own live story at that address.
 * Returns: the story ID, or null when the address isn't the caller's.
 */
create function public.atlas_book_for(in_story_slug text, home_story_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select case when coalesce(in_story_slug, '') = '' then home_story_id
              else public.my_live_story_id(in_story_slug) end;
$$;

comment on function public.atlas_book_for(text, uuid) is
  'Internal: the book an Atlas change is made from: the address given, or the item''s home book (PREMIUM-2b).';
revoke execute on function public.atlas_book_for(text, uuid) from public, anon, authenticated;

/*
 * book_shows_item(book_id, item_kind, item_id): whether a book shows a character, Story world
 * entry or relationship, its own or the series'.
 */
create function public.book_shows_item(book_id uuid, item_kind text, item_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case item_kind
    when 'character' then exists (select 1 from public.book_characters(book_id) as shown where shown.id = item_id)
    when 'entry' then exists (select 1 from public.book_bible_entries(book_id) as shown where shown.id = item_id)
    when 'relationship' then exists (select 1 from public.book_relationships(book_id) as shown where shown.id = item_id)
    else false
  end;
$$;

comment on function public.book_shows_item(uuid, text, uuid) is
  'Internal: whether a book shows a character, entry or relationship, its own or the series'' (PREMIUM-2b).';
revoke execute on function public.book_shows_item(uuid, text, uuid) from public, anon, authenticated;

/*
 * save_book_details(book_id, item_kind, item_id, details): saves one book's own details for a
 * series item made in another book: any of first_appearance_chapter_id, show_from_chapter_id,
 * map_x and map_y in details (a key that is there with null clears it). A series relationship
 * gets its use row here the first time. Fits in: update_story_character(),
 * set_plan_item_show_from() and set_character_map_position().
 */
create function public.save_book_details(book_id uuid, item_kind text, item_id uuid, details jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: the book's use row, made when a relationship's book sets a chapter for the first time.
  insert into public.story_series_item_uses (series_id, story_id, user_id, item_kind, item_id)
  values (public.book_series_id(book_id), book_id, (select auth.uid()), item_kind, item_id)
  on conflict on constraint story_series_item_uses_one_per_book do nothing;
  -- Step 2: only the details given change.
  update public.story_series_item_uses as uses set
    first_appearance_chapter_id = case when details ? 'first_appearance_chapter_id'
      then (details ->> 'first_appearance_chapter_id')::uuid else uses.first_appearance_chapter_id end,
    show_from_chapter_id = case when details ? 'show_from_chapter_id'
      then (details ->> 'show_from_chapter_id')::uuid else uses.show_from_chapter_id end,
    map_x = case when details ? 'map_x' then (details ->> 'map_x')::smallint else uses.map_x end,
    map_y = case when details ? 'map_y' then (details ->> 'map_y')::smallint else uses.map_y end
  where uses.story_id = book_id and uses.item_kind = save_book_details.item_kind
    and uses.item_id = save_book_details.item_id;
end;
$$;

comment on function public.save_book_details(uuid, text, uuid, jsonb) is
  'Internal: one book''s own first appearance, "show from" chapter or map place for a series item made in another book (PREMIUM-2b).';
revoke execute on function public.save_book_details(uuid, text, uuid, jsonb) from public, anon, authenticated;

drop function public.update_story_character(uuid, jsonb);

/*
 * update_story_character(character_id, changes, in_story_slug): changes one of the caller's
 * characters: name, role, gender, sheet text, custom values, first appearance or picture alt text
 * (S1-E17-08 to S1-E17-11; GAPS-3). A series character changes in every book; its first
 * appearance is the book's own, saved for the book at in_story_slug (PREMIUM-2b).
 * Inputs: the character's ID, the changes as JSON, and the address of the book the writer is in
 * (optional; the character's own book when left out). Returns: { outcome, updated_at }.
 * Raises insufficient_privilege when signed out, check_violation for unknown fields or chapters.
 */
create function public.update_story_character(character_id uuid, changes jsonb, in_story_slug text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_character public.story_characters;
  book_id uuid;
  saved_at timestamptz;
begin
  -- Step 1: a signed-in writer, their own character, and a book that shows it.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your characters.' using errcode = 'insufficient_privilege';
  end if;
  target_character := public.my_story_character(character_id);
  book_id := public.atlas_book_for(in_story_slug, target_character.story_id);
  if target_character.id is null or book_id is null
     or not public.book_shows_item(book_id, 'character', target_character.id) then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the texts use only known fields and stay within bounds. A series character may hold
  -- a value for the own fields of any book that uses it.
  perform public.check_character_texts(coalesce(changes -> 'sheet', '{}'::jsonb), public.character_sheet_keys());
  perform public.check_character_texts(coalesce(changes -> 'custom', '{}'::jsonb), coalesce((
    select array_agg(fields.id::text) from public.story_character_fields as fields
    where fields.story_id = target_character.story_id
       or fields.story_id in (select uses.story_id from public.story_series_item_uses as uses
                              where uses.item_kind = 'character' and uses.item_id = target_character.id)),
    '{}'::text[]));
  -- Step 3: the first appearance of another book is that book's own.
  if changes ? 'first_appearance' and book_id <> target_character.story_id then
    perform public.save_book_details(book_id, 'character', target_character.id, jsonb_build_object(
      'first_appearance_chapter_id', public.chapter_of_story(book_id, changes ->> 'first_appearance')));
    changes := changes - 'first_appearance';
  end if;
  -- Step 4: change only what was given; the table's checks refuse the rest (an unknown gender
  -- among them). An empty gender means "not set".
  update public.story_characters set
    name = coalesce(btrim(changes ->> 'name'), name),
    role = coalesce(changes ->> 'role', role),
    gender = case when changes ? 'gender' then nullif(changes ->> 'gender', '') else gender end,
    sheet = sheet || coalesce(changes -> 'sheet', '{}'::jsonb),
    custom_values = custom_values || coalesce(changes -> 'custom', '{}'::jsonb),
    first_appearance_chapter_id = case when changes ? 'first_appearance'
      then public.chapter_of_story(target_character.story_id, changes ->> 'first_appearance')
      else first_appearance_chapter_id end,
    picture_alt = coalesce(btrim(changes ->> 'picture_alt'), picture_alt)
  where story_characters.id = target_character.id
  returning updated_at into saved_at;
  return jsonb_build_object('outcome', 'ok', 'updated_at', saved_at);
end;
$$;

comment on function public.update_story_character(uuid, jsonb, text) is
  'Changes one of the caller''s characters: name, role, gender, sheet text, custom values, first appearance or picture alt text (S1-E17-08 to S1-E17-11; GAPS-3). A series character changes in every book; its first appearance stays with each book (PREMIUM-2b).';
revoke execute on function public.update_story_character(uuid, jsonb, text) from public, anon;
grant execute on function public.update_story_character(uuid, jsonb, text) to authenticated;

drop function public.set_plan_item_show_from(uuid, text);

/*
 * set_plan_item_show_from(item_id, chapter_code, in_story_slug): sets or clears the chapter a
 * public character, relationship, entry or event waits for (S1-E17-35; story 6.14). For a series
 * item seen from another book, the chapter is that book's and is saved for it (PREMIUM-2b).
 * Inputs: the item's ID, a chapter code or '' to clear, the book's address (optional).
 * Returns: { outcome }. Raises check_violation (no_guard, unknown_chapter).
 */
create function public.set_plan_item_show_from(item_id uuid, chapter_code text, in_story_slug text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  item_kind text;
  item_story_id uuid;
  book_id uuid;
  guard_chapter_id uuid;
begin
  -- Step 1: a signed-in writer and their own item of a kind that takes a guard.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your settings.' using errcode = 'insufficient_privilege';
  end if;
  item_kind := public.my_plan_item_kind(item_id);
  if item_kind is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  if item_kind not in ('character', 'relationship', 'entry', 'event') then
    raise exception 'Only characters, relationships, entries and events wait for a chapter.'
      using errcode = 'check_violation', hint = 'no_guard';
  end if;
  -- Step 2: the item's own book, and the book the writer is in, which must show it.
  select coalesce(
      (select story_id from public.story_characters where id = item_id),
      (select story_id from public.story_character_relationships where id = item_id),
      (select story_id from public.story_bible_entries where id = item_id),
      (select story_id from public.story_events where id = item_id))
    into item_story_id;
  book_id := public.atlas_book_for(in_story_slug, item_story_id);
  if book_id is null or (book_id <> item_story_id and not public.book_shows_item(book_id, item_kind, item_id)) then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 3: the chapter, one of that book's.
  if coalesce(chapter_code, '') <> '' then
    select chapters.id into guard_chapter_id from public.chapters
    where chapters.code = chapter_code and chapters.story_id = book_id and chapters.deleted_at is null;
    if guard_chapter_id is null then
      raise exception 'That chapter isn''t part of this story.'
        using errcode = 'check_violation', hint = 'unknown_chapter';
    end if;
  end if;
  -- Step 4: another book's chapter is saved for that book; the home book's on the item.
  if book_id <> item_story_id then
    perform public.save_book_details(book_id, item_kind, item_id,
      jsonb_build_object('show_from_chapter_id', guard_chapter_id));
    return jsonb_build_object('outcome', 'ok');
  end if;
  case item_kind
    when 'character' then update public.story_characters set show_from_chapter_id = guard_chapter_id where id = item_id;
    when 'relationship' then update public.story_character_relationships set show_from_chapter_id = guard_chapter_id where id = item_id;
    when 'entry' then update public.story_bible_entries set show_from_chapter_id = guard_chapter_id where id = item_id;
    when 'event' then update public.story_events set show_from_chapter_id = guard_chapter_id where id = item_id;
  end case;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

comment on function public.set_plan_item_show_from(uuid, text, text) is
  'Sets or clears the chapter a public character, relationship, entry or event waits for (S1-E17-35; story 6.14); a series item''s chapter stays with each book (PREMIUM-2b).';
revoke execute on function public.set_plan_item_show_from(uuid, text, text) from public, anon;
grant execute on function public.set_plan_item_show_from(uuid, text, text) to authenticated;

drop function public.set_character_map_position(uuid, integer, integer);

/*
 * set_character_map_position(character_id, x, y, in_story_slug): saves where the writer put a
 * character's card on the relationship map (G10b2); each book keeps its own map (PREMIUM-2b).
 * Returns: { outcome }. The table's checks refuse a place off the map.
 */
create function public.set_character_map_position(character_id uuid, x integer, y integer, in_story_slug text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.story_characters;
  book_id uuid;
begin
  -- Step 1: a signed-in writer, their own character, and a book that shows it.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your characters.' using errcode = 'insufficient_privilege';
  end if;
  target := public.my_story_character(character_id);
  book_id := public.atlas_book_for(in_story_slug, target.story_id);
  if target.id is null or book_id is null or not public.book_shows_item(book_id, 'character', target.id) then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the place, on the item for its own book and on the use row for any other.
  if book_id <> target.story_id then
    perform public.save_book_details(book_id, 'character', target.id, jsonb_build_object('map_x', x, 'map_y', y));
  else
    update public.story_characters set map_x = x, map_y = y where id = target.id;
  end if;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

comment on function public.set_character_map_position(uuid, integer, integer, text) is
  'Saves where the writer put a character''s card on the relationship map (G10b2); each book keeps its own (PREMIUM-2b).';
revoke execute on function public.set_character_map_position(uuid, integer, integer, text) from public, anon;
grant execute on function public.set_character_map_position(uuid, integer, integer, text) to authenticated;

/*
 * clear_map_positions(story_slug): "Arrange for me" forgets where the writer put the cards on a
 * story's relationship map (G10b2), for the series characters it uses too (PREMIUM-2b).
 */
create or replace function public.clear_map_positions(story_slug text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_story_id uuid;
begin
  -- Step 1: a signed-in writer and their own live story.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your characters.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: every saved place in this book goes; the map lays the cards out again.
  update public.story_characters set map_x = null, map_y = null
  where story_id = target_story_id and map_x is not null;
  update public.story_series_item_uses set map_x = null, map_y = null
  where story_id = target_story_id and item_kind = 'character' and map_x is not null;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

drop function public.character_appearances(uuid);

/*
 * character_appearances(character_id, in_story_slug): the chapters one of the caller's characters
 * is the point of view of or present in (S1-E17-12), in the book the writer is in (PREMIUM-2b).
 * Returns: { outcome, chapters: [{ code, position, title, is_pov, is_present }] }.
 */
create function public.character_appearances(character_id uuid, in_story_slug text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target_character public.story_characters;
  book_id uuid;
begin
  -- Step 1: a signed-in writer, their own character, and a book that shows it.
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your characters.' using errcode = 'insufficient_privilege';
  end if;
  target_character := public.my_story_character(character_id);
  book_id := public.atlas_book_for(in_story_slug, target_character.story_id);
  if target_character.id is null or book_id is null
     or not public.book_shows_item(book_id, 'character', target_character.id) then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: that book's chapters where the character leads or is present.
  return jsonb_build_object('outcome', 'ok', 'chapters', coalesce((
    select jsonb_agg(jsonb_build_object(
        'code', chapters.code, 'position', chapters.position, 'title', chapters.draft_title,
        'is_pov', plans.pov_character_id is not distinct from target_character.id,
        'is_present', exists (select 1 from public.chapter_plan_characters as present
          where present.chapter_id = plans.chapter_id and present.character_id = target_character.id))
      order by chapters.position)
    from public.chapter_plans as plans
    join public.chapters on chapters.id = plans.chapter_id
    where plans.story_id = book_id
      and chapters.deleted_at is null
      and (plans.pov_character_id = target_character.id
        or exists (select 1 from public.chapter_plan_characters as present
          where present.chapter_id = plans.chapter_id and present.character_id = target_character.id))
  ), '[]'::jsonb));
end;
$$;

comment on function public.character_appearances(uuid, text) is
  'The chapters one of the caller''s characters is the point of view of or present in, in the book the writer is in (S1-E17-12; PREMIUM-2b).';
revoke execute on function public.character_appearances(uuid, text) from public, anon;
grant execute on function public.character_appearances(uuid, text) to authenticated;

drop function public.character_mentions(uuid);

/*
 * character_mentions(character_id, in_story_slug): where one of the caller's characters is linked
 * with [[their name]] or an alias (S1-E17-12), in the book the writer is in (PREMIUM-2b).
 * Returns: { outcome, items: [{ kind, ref, title, chapter }] }.
 */
create function public.character_mentions(character_id uuid, in_story_slug text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target_character public.story_characters;
  book_id uuid;
  -- Each name as a link would be written, in lower case: "[[ana]]", "[[ani]]".
  wanted text[];
begin
  -- Step 1: a signed-in writer, their own character, and a book that shows it.
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your characters.' using errcode = 'insufficient_privilege';
  end if;
  target_character := public.my_story_character(character_id);
  book_id := public.atlas_book_for(in_story_slug, target_character.story_id);
  if target_character.id is null or book_id is null
     or not public.book_shows_item(book_id, 'character', target_character.id) then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: every text of that book that links one of the names.
  wanted := array(select lower('[[' || name || ']]')
    from unnest(public.character_link_names(target_character)) as name);
  return jsonb_build_object('outcome', 'ok', 'items', coalesce((
    select jsonb_agg(jsonb_build_object('kind', texts.kind, 'ref', texts.ref,
        'title', texts.title, 'chapter', texts.chapter)
      order by array_position(array['character', 'entry', 'chapter', 'scene', 'idea', 'event'],
        texts.kind), lower(texts.title), texts.ref)
    from public.story_search_texts(book_id) as texts
    -- Marketing notes are for readers outside the book; the sheet doesn't list them.
    where texts.kind <> 'marketing'
      and not (texts.kind = 'character' and texts.ref = target_character.id::text)
      and exists (select 1 from unnest(wanted) as link
        where strpos(lower(texts.haystack), link) > 0)
  ), '[]'::jsonb));
end;
$$;

comment on function public.character_mentions(uuid, text) is
  'Where one of the caller''s characters is linked with [[their name]] or an alias, in the book the writer is in (S1-E17-12; PREMIUM-2b).';
revoke execute on function public.character_mentions(uuid, text) from public, anon;
grant execute on function public.character_mentions(uuid, text) to authenticated;

/*
 * relationship_home(from_character, to_character): the book a new relationship between two of the
 * writer's characters belongs to, and its series (PREMIUM-2b).
 * - Two series characters of the same series: a series relationship, kept in the first one's book.
 * - A book's own character and a series character that book uses: the book's own relationship.
 * - Two of one book's own characters: that book's, as before.
 * Returns: (story_id, series_id). Raises check_violation (different_stories) otherwise.
 */
create function public.relationship_home(from_character public.story_characters, to_character public.story_characters,
  out story_id uuid, out series_id uuid)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  book_character public.story_characters;
  series_character public.story_characters;
begin
  -- Step 1: both belong to the same series, so the relationship does too.
  if from_character.series_id is not null and from_character.series_id = to_character.series_id then
    story_id := from_character.story_id;
    series_id := from_character.series_id;
    return;
  end if;
  -- Step 2: both belong to the same book only.
  if from_character.series_id is null and to_character.series_id is null then
    if from_character.story_id <> to_character.story_id then
      raise exception 'Both characters must be in the same story.'
        using errcode = 'check_violation', hint = 'different_stories';
    end if;
    story_id := from_character.story_id;
    return;
  end if;
  -- Step 3: one is a book's own, the other a series character that book must use.
  if from_character.series_id is null then
    book_character := from_character;
    series_character := to_character;
  else
    book_character := to_character;
    series_character := from_character;
  end if;
  if not public.book_shows_item(book_character.story_id, 'character', series_character.id) then
    raise exception 'Both characters must be in the same story.'
      using errcode = 'check_violation', hint = 'different_stories';
  end if;
  story_id := book_character.story_id;
end;
$$;

comment on function public.relationship_home(public.story_characters, public.story_characters) is
  'Internal: the book and series a new relationship between two characters belongs to (PREMIUM-2b).';
revoke execute on function public.relationship_home(public.story_characters, public.story_characters) from public, anon, authenticated;

/*
 * add_character_relationship(...): records how two of the caller's characters are connected,
 * once: the same relationship a second time is refused (S1-E17-14, G10b, GAPS-3). Between two
 * series characters it belongs to the series and shows in every book that uses both; between a
 * book's own character and a series one, it is that book's (PREMIUM-2b).
 * Returns: { outcome, id }. Raises check_violation (different_stories, too_many_relationships,
 * already_there) and the table's checks.
 */
create or replace function public.add_character_relationship(from_character_id uuid, to_character_id uuid,
  relationship_kind text, custom_label text, note text, reverse_label text default '',
  cousin_degree integer default null, cousin_removed integer default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  from_character public.story_characters;
  to_character public.story_characters;
  home record;
  is_custom boolean := relationship_kind = 'custom';
  is_cousin boolean := relationship_kind = 'cousin_of';
  -- The types that say the same thing from both sides.
  reads_both_ways boolean := relationship_kind in
    ('sibling_of', 'partner_of', 'cousin_of', 'friend_of', 'ally_of', 'enemy_of');
  new_id uuid;
begin
  -- Step 1: a signed-in writer and two of their own characters.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your characters.' using errcode = 'insufficient_privilege';
  end if;
  from_character := public.my_story_character(from_character_id);
  to_character := public.my_story_character(to_character_id);
  if from_character.id is null or to_character.id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the book (and series) it belongs to, within the bound.
  select * into home from public.relationship_home(from_character, to_character);
  -- One add at a time per story, so two clicks at once can't both pass the checks below.
  perform pg_advisory_xact_lock(hashtext('story_character_relationships:' || home.story_id));
  if (select count(*) from public.story_character_relationships
      where story_id = home.story_id) >= 2000 then
    raise exception 'A story can hold at most 2,000 relationships.'
      using errcode = 'check_violation', hint = 'too_many_relationships';
  end if;
  -- Step 3: the same relationship is recorded once.
  if not is_custom and exists (
    select 1 from public.story_character_relationships as existing
    where existing.kind = relationship_kind
      and ((existing.from_character_id = from_character.id and existing.to_character_id = to_character.id)
        or (reads_both_ways
            and existing.from_character_id = to_character.id and existing.to_character_id = from_character.id))
  ) then
    raise exception 'That relationship is already there.'
      using errcode = 'check_violation', hint = 'already_there';
  end if;
  -- Step 4: the relationship; values that don't belong to its type are dropped, and the table's
  -- checks refuse the rest (a custom one with no label, a cousin with no degree).
  insert into public.story_character_relationships
    (story_id, series_id, user_id, from_character_id, to_character_id, kind, custom_label,
     reverse_label, note, cousin_degree, cousin_removed)
  values (home.story_id, home.series_id, from_character.user_id, from_character.id, to_character.id,
    relationship_kind,
    case when is_custom then btrim(coalesce(custom_label, '')) else '' end,
    case when is_custom then btrim(coalesce(reverse_label, '')) else '' end,
    btrim(coalesce(note, '')),
    case when is_cousin then cousin_degree end,
    case when is_cousin then coalesce(cousin_removed, 0) end)
  returning id into new_id;
  return jsonb_build_object('outcome', 'ok', 'id', new_id);
end;
$$;

-- ---------------------------------------------------------------------------------------------
-- 7. Putting items in the series and using them in another book
-- ---------------------------------------------------------------------------------------------

/*
 * my_series_item_home(item_kind, item_id): the home book of one of the caller's characters, Story
 * world entries or ideas, or null when it isn't theirs or its story is deleted.
 */
create function public.my_series_item_home(item_kind text, item_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select case item_kind
    when 'character' then (public.my_story_character(item_id)).story_id
    when 'entry' then (public.my_bible_entry(item_id)).story_id
    when 'idea' then (public.my_story_idea(item_id)).story_id
  end;
$$;

comment on function public.my_series_item_home(text, uuid) is
  'Internal: the home book of one of the caller''s characters, entries or ideas (PREMIUM-2b).';
revoke execute on function public.my_series_item_home(text, uuid) from public, anon, authenticated;

/*
 * move_plan_item_to_series(item_kind, item_id): puts one of the writer's characters, Story world
 * entries or ideas into the series its book is in, so every book can use it (board E42; E41
 * builds on it in PREMIUM-2c). A character's relationships with other series characters join the
 * series with it. Inputs: 'character', 'entry' or 'idea' and the item's ID.
 * Returns: { outcome }. Raises check_violation (not_in_series) for a book in no series, and
 * insufficient_privilege (premium) once premium closes for a free writer.
 */
create function public.move_plan_item_to_series(item_kind text, item_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  home_story_id uuid;
  target_series_id uuid;
begin
  -- Step 1: a signed-in writer, their own item, in a book that is in a series.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your Atlas.' using errcode = 'insufficient_privilege';
  end if;
  home_story_id := public.my_series_item_home(item_kind, item_id);
  if home_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  target_series_id := public.book_series_id(home_story_id);
  if target_series_id is null then
    raise exception 'This book is not in a series.' using errcode = 'check_violation', hint = 'not_in_series';
  end if;
  -- Step 2: adding new series items is premium (PREMIUM-1; open to all while we test).
  perform public.require_series_premium();
  -- Step 3: the item joins the series; a character's relationships with series characters too.
  case item_kind
    when 'character' then
      update public.story_characters set series_id = target_series_id where id = item_id;
      update public.story_character_relationships as links set series_id = target_series_id
      where links.series_id is null and (links.from_character_id = item_id or links.to_character_id = item_id)
        and (select series_id from public.story_characters where id = links.from_character_id) = target_series_id
        and (select series_id from public.story_characters where id = links.to_character_id) = target_series_id;
    when 'entry' then
      update public.story_bible_entries set series_id = target_series_id where id = item_id;
    when 'idea' then
      update public.story_ideas set series_id = target_series_id where id = item_id;
  end case;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

comment on function public.move_plan_item_to_series(text, uuid) is
  'Puts one of the writer''s characters, Story world entries or ideas into its book''s series, so every book of the series can use it (PREMIUM-2b, board E42).';
revoke execute on function public.move_plan_item_to_series(text, uuid) from public, anon;
grant execute on function public.move_plan_item_to_series(text, uuid) to authenticated;

/*
 * use_series_item(story_slug, item_kind, item_id): "Add from the series" (board E42): a book starts
 * using a series character or Story world entry made in another book of its series.
 * Returns: { outcome }. Raises check_violation (not_in_series, not_in_this_series) and
 * insufficient_privilege (premium) once premium closes for a free writer.
 */
create function public.use_series_item(story_slug text, item_kind text, item_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  book_id uuid;
  book_series uuid;
  item_home uuid;
  item_series uuid;
begin
  -- Step 1: a signed-in writer, their own book in a series, and their own item.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your Atlas.' using errcode = 'insufficient_privilege';
  end if;
  book_id := public.my_live_story_id(story_slug);
  item_home := public.my_series_item_home(item_kind, item_id);
  if book_id is null or item_home is null or item_kind not in ('character', 'entry') then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  book_series := public.book_series_id(book_id);
  if book_series is null then
    raise exception 'This book is not in a series.' using errcode = 'check_violation', hint = 'not_in_series';
  end if;
  -- Step 2: the item belongs to the same series.
  select coalesce(
      (select series_id from public.story_characters where id = item_id and item_kind = 'character'),
      (select series_id from public.story_bible_entries where id = item_id and item_kind = 'entry'))
    into item_series;
  if item_series is distinct from book_series then
    raise exception 'That item is not in this book''s series.'
      using errcode = 'check_violation', hint = 'not_in_this_series';
  end if;
  -- Step 3: its own book uses it already; any other book gets a use row (premium).
  if item_home <> book_id then
    perform public.require_series_premium();
    insert into public.story_series_item_uses (series_id, story_id, user_id, item_kind, item_id)
    values (book_series, book_id, (select auth.uid()), item_kind, item_id)
    on conflict on constraint story_series_item_uses_one_per_book do nothing;
  end if;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

comment on function public.use_series_item(text, text, uuid) is
  '"Add from the series": a book starts using a series character or Story world entry made in another of its books (PREMIUM-2b, board E42).';
revoke execute on function public.use_series_item(text, text, uuid) from public, anon;
grant execute on function public.use_series_item(text, text, uuid) to authenticated;

/*
 * series_items_to_add(story_slug): the series characters and Story world entries a book doesn't
 * use yet, for "Add from the series" (board E42).
 * Returns: { outcome, items: [{ kind, id, name, role, summary, book_title }] }, characters first,
 * each by name. A book in no series gets an empty list.
 */
create function public.series_items_to_add(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  book_id uuid;
  book_series uuid;
begin
  -- Step 1: a signed-in writer and their own book.
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your Atlas.' using errcode = 'insufficient_privilege';
  end if;
  book_id := public.my_live_story_id(story_slug);
  if book_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  book_series := public.book_series_id(book_id);
  -- Step 2: the series' items that this book doesn't show, with the book each was made in.
  return jsonb_build_object('outcome', 'ok', 'items', coalesce((
    select jsonb_agg(candidates.item order by candidates.kind_place, lower(candidates.name))
    from (
      select 1 as kind_place, characters.name, jsonb_build_object('kind', 'character',
          'id', characters.id, 'name', characters.name, 'role', characters.role,
          'summary', coalesce(characters.sheet ->> 'summary', ''), 'book_title', stories.title) as item
      from public.story_characters as characters
      join public.stories on stories.id = characters.story_id and stories.deleted_at is null
      where characters.series_id = book_series
        and characters.id not in (select shown.id from public.book_characters(book_id) as shown)
      union all
      select 2, entries.title, jsonb_build_object('kind', 'entry', 'id', entries.id,
          'name', entries.title, 'role', null, 'summary', left(entries.body, 120),
          'book_title', stories.title)
      from public.story_bible_entries as entries
      join public.stories on stories.id = entries.story_id and stories.deleted_at is null
      where entries.series_id = book_series
        and entries.id not in (select shown.id from public.book_bible_entries(book_id) as shown)
    ) as candidates), '[]'::jsonb));
end;
$$;

comment on function public.series_items_to_add(text) is
  'The series characters and Story world entries a book does not use yet, for "Add from the series" (PREMIUM-2b, board E42).';
revoke execute on function public.series_items_to_add(text) from public, anon;
grant execute on function public.series_items_to_add(text) to authenticated;

-- ---------------------------------------------------------------------------------------------
-- 8. Leaving a series: the book keeps a copy of every series item it used (board E41)
-- ---------------------------------------------------------------------------------------------

/*
 * copy_moderation(old_item_id, new_item_id): a copy of a hidden or removed Atlas item stays hidden
 * or removed: the moderation team's live decision is copied onto it (rule 6: a copy must not undo
 * a moderation decision).
 */
create function public.copy_moderation(old_item_id uuid, new_item_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.moderated_items
  select copied.* from public.moderated_items as live
  cross join lateral jsonb_populate_record(live,
    jsonb_build_object('id', gen_random_uuid(), 'item_id', new_item_id)) as copied
  where live.item_type = 'atlas_item' and live.item_id = old_item_id and live.restored_at is null;
$$;

comment on function public.copy_moderation(uuid, uuid) is
  'Internal: a copied Atlas item keeps the moderation team''s live decision (PREMIUM-2b).';
revoke execute on function public.copy_moderation(uuid, uuid) from public, anon, authenticated;

/*
 * book_section_for(book_id, section_id): a Story world section of this book to file an entry
 * under: the section itself when it is the book's, the book's matching one, or a new one with the
 * same name and preset at the end of the book's list.
 */
create function public.book_section_for(book_id uuid, section_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  original public.story_bible_sections;
  found_id uuid;
begin
  -- Step 1: the book's own section, or one like it.
  select * into original from public.story_bible_sections where id = section_id;
  if original.story_id = book_id then
    return original.id;
  end if;
  found_id := public.matching_bible_section(book_id, original.id);
  if found_id is not null then
    return found_id;
  end if;
  -- Step 2: a new section with the same heading, last in the book's list.
  insert into public.story_bible_sections (story_id, user_id, preset, name, position, is_private)
  values (book_id, original.user_id, original.preset, original.name,
    coalesce((select max(position) from public.story_bible_sections where story_id = book_id), 0) + 1,
    original.is_private)
  returning id into found_id;
  return found_id;
end;
$$;

comment on function public.book_section_for(uuid, uuid) is
  'Internal: the Story world section of a book that an entry from another book files under, made when the book has none like it (PREMIUM-2b).';
revoke execute on function public.book_section_for(uuid, uuid) from public, anon, authenticated;

/*
 * first_other_book(target_series_id, leaving_story_id, item_kind, item_id): the first book of the
 * series, in the series' order, that uses an item and isn't the one leaving. With item_kind null
 * it is simply the first other live book of the series. Returns: a story ID, or null.
 */
create function public.first_other_book(target_series_id uuid, leaving_story_id uuid, item_kind text, item_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select books.story_id from public.story_series_stories as books
  join public.stories on stories.id = books.story_id and stories.deleted_at is null
  where books.series_id = target_series_id and books.story_id <> leaving_story_id
    and (item_kind is null or exists (
      select 1 from public.story_series_item_uses as uses
      where uses.story_id = books.story_id and uses.item_kind = first_other_book.item_kind
        and uses.item_id = first_other_book.item_id))
  order by books.position
  limit 1;
$$;

comment on function public.first_other_book(uuid, uuid, text, uuid) is
  'Internal: the first other book of a series that uses an item, in the series'' order (PREMIUM-2b).';
revoke execute on function public.first_other_book(uuid, uuid, text, uuid) from public, anon, authenticated;

/*
 * take_book_details(item_kind, item_id, new_home_id): when a series item's home book leaves, the
 * next book becomes its home and its own details move onto the item; its use row goes.
 * Returns: that book's details as JSON (first_appearance_chapter_id, show_from_chapter_id, map_x,
 * map_y), all null when it had none.
 */
create function public.take_book_details(item_kind text, item_id uuid, new_home_id uuid)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  with taken as (
    delete from public.story_series_item_uses as uses
    where uses.story_id = new_home_id and uses.item_kind = take_book_details.item_kind
      and uses.item_id = take_book_details.item_id
    returning uses.first_appearance_chapter_id, uses.show_from_chapter_id, uses.map_x, uses.map_y)
  select coalesce((select to_jsonb(taken) from taken),
    '{"first_appearance_chapter_id": null, "show_from_chapter_id": null, "map_x": null, "map_y": null}'::jsonb);
$$;

comment on function public.take_book_details(text, uuid, uuid) is
  'Internal: a series item''s new home book takes its own details onto the item (PREMIUM-2b).';
revoke execute on function public.take_book_details(text, uuid, uuid) from public, anon, authenticated;

/*
 * release_series_characters(target_series_id, leaving_story_id): every series character the
 * leaving book shows becomes the book's own. A character made in this book that no other book
 * uses simply leaves the series; any other gets a copy for this book, with this book's details,
 * and when it was made here the series keeps it in the next book that uses it.
 * Returns: { old character ID: copy's ID } for the characters that were copied.
 */
create function public.release_series_characters(target_series_id uuid, leaving_story_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  seen public.story_characters;
  home_story_id uuid;
  new_home_id uuid;
  copy_id uuid;
  id_map jsonb := '{}'::jsonb;
begin
  foreach seen in array array(select shown from public.book_characters(leaving_story_id) as shown
                              where shown.series_id = target_series_id) loop
    home_story_id := (select story_id from public.story_characters where id = seen.id);
    new_home_id := public.first_other_book(target_series_id, leaving_story_id, 'character', seen.id);
    -- Step 1: only this book used it, so it just stops being a series character.
    if home_story_id = leaving_story_id and new_home_id is null then
      update public.story_characters set series_id = null where id = seen.id;
      continue;
    end if;
    -- Step 2: a copy for this book, with this book's details. The picture stays with the series
    -- character, because a picture belongs to one item (its file goes when that item does).
    copy_id := gen_random_uuid();
    insert into public.story_characters
    select * from jsonb_populate_record(seen, jsonb_build_object('id', copy_id, 'story_id', leaving_story_id,
      'series_id', null, 'picture_id', null));
    perform public.copy_moderation(seen.id, copy_id);
    id_map := id_map || jsonb_build_object(seen.id::text, copy_id);
    -- Step 3: a character made here moves to the next book that uses it, with that book's details.
    if home_story_id = leaving_story_id then
      update public.story_characters as characters set story_id = new_home_id,
          first_appearance_chapter_id = (details ->> 'first_appearance_chapter_id')::uuid,
          show_from_chapter_id = (details ->> 'show_from_chapter_id')::uuid,
          map_x = (details ->> 'map_x')::smallint, map_y = (details ->> 'map_y')::smallint
      from public.take_book_details('character', seen.id, new_home_id) as details
      where characters.id = seen.id;
    end if;
  end loop;
  return id_map;
end;
$$;

comment on function public.release_series_characters(uuid, uuid) is
  'Internal: a book leaving a series keeps every series character it used, as its own (PREMIUM-2b).';
revoke execute on function public.release_series_characters(uuid, uuid) from public, anon, authenticated;

/*
 * release_series_relationships(target_series_id, leaving_story_id, id_map, shown): every series
 * relationship the leaving book showed (shown, read before the characters were released) becomes
 * the book's own, between the book's characters (id_map). The series keeps its relationships for
 * the other books; one between characters that are now this book's alone goes from the series.
 */
create function public.release_series_relationships(target_series_id uuid, leaving_story_id uuid,
  id_map jsonb, shown public.story_character_relationships[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  seen public.story_character_relationships;
  from_id uuid;
  to_id uuid;
  ends_left_series boolean;
  copy_id uuid;
begin
  foreach seen in array coalesce(shown, '{}') loop
    -- Step 1: the book's characters at each end, and whether an end left the series.
    from_id := coalesce((id_map ->> seen.from_character_id::text)::uuid, seen.from_character_id);
    to_id := coalesce((id_map ->> seen.to_character_id::text)::uuid, seen.to_character_id);
    ends_left_series := exists (select 1 from public.story_characters
      where id in (seen.from_character_id, seen.to_character_id) and series_id is null);
    -- Step 2: both ends are this book's own originals now, so the relationship stays here as it is.
    if ends_left_series and from_id = seen.from_character_id and to_id = seen.to_character_id then
      update public.story_character_relationships set series_id = null, story_id = leaving_story_id,
        show_from_chapter_id = seen.show_from_chapter_id
      where id = seen.id;
      continue;
    end if;
    -- Step 3: a copy for this book, between this book's characters.
    copy_id := gen_random_uuid();
    insert into public.story_character_relationships
    select * from jsonb_populate_record(seen, jsonb_build_object('id', copy_id, 'story_id', leaving_story_id,
      'series_id', null, 'from_character_id', from_id, 'to_character_id', to_id));
    perform public.copy_moderation(seen.id, copy_id);
    -- Step 4: one end is this book's alone now, so the series no longer has the relationship.
    if ends_left_series then
      delete from public.story_character_relationships where id = seen.id;
    end if;
  end loop;
  -- Step 5: series relationships kept in this book move to the next book, with its chapter.
  update public.story_character_relationships as links
  set story_id = public.first_other_book(target_series_id, leaving_story_id, null, null),
      show_from_chapter_id = (public.take_book_details('relationship', links.id,
        public.first_other_book(target_series_id, leaving_story_id, null, null)) ->> 'show_from_chapter_id')::uuid
  where links.series_id = target_series_id and links.story_id = leaving_story_id
    and public.first_other_book(target_series_id, leaving_story_id, null, null) is not null;
end;
$$;

comment on function public.release_series_relationships(uuid, uuid, jsonb, public.story_character_relationships[]) is
  'Internal: a book leaving a series keeps every series relationship it showed, as its own (PREMIUM-2b).';
revoke execute on function public.release_series_relationships(uuid, uuid, jsonb, public.story_character_relationships[]) from public, anon, authenticated;

/*
 * repoint_book_characters(book_id, id_map): the book's own relationships, chapter plans and scenes
 * that named a series character now name the book's copy of it.
 */
create function public.repoint_book_characters(book_id uuid, id_map jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.story_character_relationships set from_character_id = (id_map ->> from_character_id::text)::uuid
  where story_id = book_id and series_id is null and id_map ? from_character_id::text;
  update public.story_character_relationships set to_character_id = (id_map ->> to_character_id::text)::uuid
  where story_id = book_id and series_id is null and id_map ? to_character_id::text;
  update public.chapter_plan_characters set character_id = (id_map ->> character_id::text)::uuid
  where story_id = book_id and id_map ? character_id::text;
  update public.chapter_plans set pov_character_id = (id_map ->> pov_character_id::text)::uuid
  where story_id = book_id and id_map ? pov_character_id::text;
  update public.chapter_scenes set pov_character_id = (id_map ->> pov_character_id::text)::uuid
  where story_id = book_id and id_map ? pov_character_id::text;
$$;

comment on function public.repoint_book_characters(uuid, jsonb) is
  'Internal: a book''s own relationships, chapter plans and scenes point to its copies of series characters (PREMIUM-2b).';
revoke execute on function public.repoint_book_characters(uuid, jsonb) from public, anon, authenticated;

/*
 * release_series_entries(target_series_id, leaving_story_id): like the characters: every series
 * Story world entry the leaving book shows becomes the book's own, filed under one of its own
 * sections; one made here moves to the next book that uses it.
 */
create function public.release_series_entries(target_series_id uuid, leaving_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  seen public.story_bible_entries;
  home_story_id uuid;
  new_home_id uuid;
  copy_id uuid;
begin
  foreach seen in array array(select shown from public.book_bible_entries(leaving_story_id) as shown
                              where shown.series_id = target_series_id) loop
    home_story_id := (select story_id from public.story_bible_entries where id = seen.id);
    new_home_id := public.first_other_book(target_series_id, leaving_story_id, 'entry', seen.id);
    -- Step 1: only this book used it, so it just stops being a series entry.
    if home_story_id = leaving_story_id and new_home_id is null then
      update public.story_bible_entries set series_id = null where id = seen.id;
      continue;
    end if;
    -- Step 2: a copy for this book, under one of the book's own sections.
    copy_id := gen_random_uuid();
    insert into public.story_bible_entries
    select * from jsonb_populate_record(seen, jsonb_build_object('id', copy_id, 'story_id', leaving_story_id,
      'series_id', null, 'section_id', public.book_section_for(leaving_story_id, seen.section_id)));
    perform public.copy_moderation(seen.id, copy_id);
    -- Step 3: an entry made here moves to the next book that uses it.
    if home_story_id = leaving_story_id then
      update public.story_bible_entries as entries set story_id = new_home_id,
          section_id = public.book_section_for(new_home_id, entries.section_id),
          show_from_chapter_id = (details ->> 'show_from_chapter_id')::uuid
      from public.take_book_details('entry', seen.id, new_home_id) as details
      where entries.id = seen.id;
    end if;
  end loop;
end;
$$;

comment on function public.release_series_entries(uuid, uuid) is
  'Internal: a book leaving a series keeps every series Story world entry it used, as its own (PREMIUM-2b).';
revoke execute on function public.release_series_entries(uuid, uuid) from public, anon, authenticated;

/*
 * release_series_ideas(target_series_id, leaving_story_id): the leaving book keeps every series
 * idea as its own; the series keeps a copy of the ones made here, in its next book.
 */
create function public.release_series_ideas(target_series_id uuid, leaving_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  next_book_id uuid := public.first_other_book(target_series_id, leaving_story_id, null, null);
begin
  -- Step 1: the series keeps a copy of the ideas made here, in its next book.
  if next_book_id is not null then
    insert into public.story_ideas
    select copied.* from public.story_ideas as ideas
    cross join lateral jsonb_populate_record(ideas,
      jsonb_build_object('id', gen_random_uuid(), 'story_id', next_book_id)) as copied
    where ideas.series_id = target_series_id and ideas.story_id = leaving_story_id;
  end if;
  -- Step 2: this book's own copies of the ideas made in its other books.
  insert into public.story_ideas
  select copied.* from public.story_ideas as ideas
  cross join lateral jsonb_populate_record(ideas, jsonb_build_object('id', gen_random_uuid(),
    'story_id', leaving_story_id, 'series_id', null)) as copied
  where ideas.series_id = target_series_id and ideas.story_id <> leaving_story_id;
  -- Step 3: the ideas made here are this book's alone now.
  update public.story_ideas set series_id = null
  where series_id = target_series_id and story_id = leaving_story_id;
end;
$$;

comment on function public.release_series_ideas(uuid, uuid) is
  'Internal: a book leaving a series keeps every series idea, as its own (PREMIUM-2b).';
revoke execute on function public.release_series_ideas(uuid, uuid) from public, anon, authenticated;

/*
 * release_series_book(target_series_id, leaving_story_id): everything a book leaving its series
 * needs so its Atlas and reader pages stay whole (board E41: "Leaving a series later gives the
 * book a copy of every series item it used"). Runs before the book's row in the series goes.
 * Fits in: remove_series_story() and delete_series().
 */
create function public.release_series_book(target_series_id uuid, leaving_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  shown_relationships public.story_character_relationships[];
  id_map jsonb;
begin
  -- Step 1: the series relationships the book shows, read while its characters still show.
  shown_relationships := array(select shown from public.book_relationships(leaving_story_id) as shown
                               where shown.series_id = target_series_id);
  -- Step 2: characters, then the relationships between them, then what points at them.
  id_map := public.release_series_characters(target_series_id, leaving_story_id);
  perform public.release_series_relationships(target_series_id, leaving_story_id, id_map, shown_relationships);
  perform public.repoint_book_characters(leaving_story_id, id_map);
  -- Step 3: Story world entries and ideas.
  perform public.release_series_entries(target_series_id, leaving_story_id);
  perform public.release_series_ideas(target_series_id, leaving_story_id);
  -- Step 4: the book uses nothing of the series any more.
  delete from public.story_series_item_uses where story_id = leaving_story_id;
end;
$$;

comment on function public.release_series_book(uuid, uuid) is
  'Internal: a book leaving its series keeps a copy of every series item it used (PREMIUM-2b, board E41).';
revoke execute on function public.release_series_book(uuid, uuid) from public, anon, authenticated;

/*
 * remove_series_story(series_slug, target_story_id): a book leaves the writer's series and keeps a
 * copy of every series item it used (PREMIUM-2a, board E40; PREMIUM-2b). The story is untouched.
 * Raises check_violation (not_found) for a series or book that isn't the writer's.
 */
create or replace function public.remove_series_story(series_slug text, target_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_series_id uuid := public.my_series_id(series_slug);
begin
  -- Step 1: the writer's own series, with this book in it.
  if target_series_id is null then
    raise exception 'There is no such series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  if not exists (select 1 from public.story_series_stories
                 where series_id = target_series_id and story_id = target_story_id) then
    raise exception 'That story is not in this series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  -- Step 2: the book keeps its copies, then leaves; the others close up the order.
  perform public.release_series_book(target_series_id, target_story_id);
  delete from public.story_series_stories where series_id = target_series_id and story_id = target_story_id;
  perform public.renumber_series(target_series_id);
end;
$$;

comment on function public.remove_series_story(text, uuid) is
  'A book leaves the writer''s series and keeps a copy of every series item it used; the story itself is untouched (PREMIUM-2a, board E40; PREMIUM-2b).';

/*
 * delete_series(series_slug): deletes the writer's series; every book stays as a story of its
 * own, with its own copy of every series item it used (PREMIUM-2a, board E40; PREMIUM-2b).
 */
create or replace function public.delete_series(series_slug text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_series_id uuid := public.my_series_id(series_slug);
  book_id uuid;
begin
  if target_series_id is null then
    raise exception 'There is no such series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  -- Step 1: each book in turn keeps its copies and leaves, so the last one keeps the originals.
  for book_id in select books.story_id from public.story_series_stories as books
                 where books.series_id = target_series_id order by books.position loop
    perform public.release_series_book(target_series_id, book_id);
    delete from public.story_series_stories where series_id = target_series_id and story_id = book_id;
  end loop;
  -- Step 2: the series itself.
  delete from public.story_series where id = target_series_id;
end;
$$;

comment on function public.delete_series(text) is
  'Deletes the writer''s series; every book stays as a story of its own, with a copy of every series item it used (PREMIUM-2a, board E40; PREMIUM-2b).';

-- ---------------------------------------------------------------------------------------------
-- 9. Download my data and Delete my account cover the new table (DoD, privacy)
-- ---------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION "public"."data_export_tables"() RETURNS TABLE("table_name" "text", "is_included" boolean, "why_left_out" "text")
    LANGUAGE "sql" IMMUTABLE
    SET "search_path" TO ''
    AS $$
  values
    ('account_deletions', true, null),
    ('account_last_used', true, null),
    ('age_check_attempts', true, null),
    ('age_check_sessions', false, 'a short-lived link to a Yoti session, deleted once the result is stored; the result is in the account part'),
    ('appeals', true, null),
    ('blocks', true, null),
    ('canva_connections', false, 'holds the keys to the person''s own Canva account, which must never leave the server'),
    ('certificates', true, null),
    ('chapter_embeds', true, null),
    ('chapter_likes', true, null),
    ('chapter_moves', true, null),
    ('chapter_plan_characters', true, null),
    ('chapter_plans', true, null),
    ('chapter_revisions', true, null),
    ('chapter_scenes', true, null),
    ('chapters', true, null),
    ('class_chapter_opens', true, null),
    ('class_competition_criteria', true, null),
    ('class_competition_entrants', true, null),
    ('class_competition_results', true, null),
    ('class_competition_scores', true, null),
    ('class_competitions', true, null),
    ('class_criteria_templates', true, null),
    ('class_point_gifts', true, null),
    ('class_teacher_points', true, null),
    ('comment_downvotes', true, null),
    ('comment_reactions', true, null),
    ('comments', true, null),
    ('customisation_change_requests', true, null),
    ('consents', true, null),
    ('conversation_members', true, null),
    ('contest_entries', true, null),
    ('conversations', true, null),
    ('email_outbox', false, 'copies of notifications waiting to be emailed; the notifications themselves are included'),
    ('email_unsubscribe_keys', false, 'a secret key for the one-click unsubscribe link'),
    ('finished_thanks', true, null),
    ('follows_stories', true, null),
    ('follows_users', true, null),
    ('forum_post_revisions', true, null),
    ('forum_posts', true, null),
    ('forum_read_marks', true, null),
    ('forum_post_votes', true, null),
    ('forum_thread_follows', true, null),
    ('forum_thread_reads', true, null),
    ('forum_threads', true, null),
    ('home_comment_picks', true, null),
    ('identity_link_requests', false, 'a ten-minute step while connecting a way to log in; the ways to log in are in the account part'),
    ('invites', true, null),
    ('landing_page_reminders', true, null),
    ('learning_path_progress', true, null),
    ('library_entries', true, null),
    ('live_session_reminders', true, null),
    ('manual_age_checks', true, null),
    ('member_last_active', true, null),
    ('messages', true, null),
    ('moderator_mail_messages', true, null),
    ('moderator_mail_threads', true, null),
    ('notification_email_settings', true, null),
    ('notifications', true, null),
    ('parental_consents', true, null),
    ('picture_checks', true, null),
    ('quote_cards', true, null),
    ('rate_limit_events', false, 'a security counter kept for two days'),
    ('reading_habits', true, null),
    ('reading_list_stories', true, null),
    ('reading_lists', true, null),
    ('reading_minutes', true, null),
    ('reading_positions', true, null),
    ('reading_preferences', true, null),
    ('reading_settings', true, null),
    ('remembered_places', true, null),
    ('report_detail_requests', true, null),
    ('reports', true, null),
    ('space_join_notes', true, null),
    ('space_members', true, null),
    ('space_moderation_log', true, null),
    ('space_blocks', true, null),
    ('spaces', true, null),
    ('statements_of_reasons', true, null),
    ('stories', true, null),
    ('story_archives', false, 'the stories of a closed account, kept for their writer; a person who brings them back gets them as their own stories'),
    ('story_bible_entries', true, null),
    ('story_bible_sections', true, null),
    ('story_character_fields', true, null),
    ('story_character_relationships', true, null),
    ('story_characters', true, null),
    ('story_events', true, null),
    ('story_ideas', true, null),
    ('story_likes', true, null),
    ('story_marketing', true, null),
    ('story_plan_acts', true, null),
    ('story_plans', true, null),
    ('story_series', true, null),
    ('story_series_stories', true, null),
    ('story_series_item_uses', true, null),
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$$;

CREATE OR REPLACE FUNCTION "public"."account_deletion_rules"() RETURNS TABLE("table_name" "text", "action" "text", "step" integer, "why" "text")
    LANGUAGE "sql" IMMUTABLE
    SET "search_path" TO ''
    AS $$
  values
    ('account_deletions', 'kept', 0, 'the record that the account was deleted, with no personal data in it'),
    ('account_last_used', 'delete', 1, null),
    ('age_check_attempts', 'delete', 1, null),
    ('age_check_sessions', 'delete', 1, null),
    ('appeals', 'kept', 0, 'a moderation record, kept as long as its statement of reasons and case (docs/retention.md)'),
    ('blocks', 'own_step', 0, 'deleted both ways: who the person blocked and who blocked them'),
    ('canva_connections', 'delete', 1, null),
    ('certificates', 'delete', 1, null),
    ('chapter_embeds', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_likes', 'delete', 1, null),
    ('chapter_moves', 'delete', 1, null),
    ('chapter_plan_characters', 'delete', 1, null),
    ('chapter_plans', 'delete', 2, null),
    ('chapter_revisions', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_scenes', 'delete', 1, null),
    ('chapters', 'own_step', 0, 'deleted unless under an open case'),
    ('class_chapter_opens', 'delete', 1, null),
    ('class_competition_criteria', 'delete', 2, null),
    ('class_competition_entrants', 'delete', 1, null),
    ('class_competition_results', 'delete', 1, null),
    ('class_competition_scores', 'delete', 1, null),
    ('class_competitions', 'delete', 3, null),
    ('class_criteria_templates', 'delete', 1, null),
    ('class_point_gifts', 'delete', 1, null),
    ('class_teacher_points', 'delete', 1, null),
    ('comment_downvotes', 'delete', 1, null),
    ('comment_reactions', 'delete', 1, null),
    ('comments', 'own_step', 0, 'deleted unless under an open case; one with replies keeps its place, with its words erased'),
    ('customisation_change_requests', 'delete', 1, null),
    ('consents', 'kept', 0, 'proof of what the person agreed to (GDPR art. 7(1)); how long after deletion is OPEN for the lawyer'),
    ('conversation_members', 'own_step', 0, 'marked deleted for the person, so the chat goes once the other person deletes it too'),
    ('contest_entries', 'delete', 1, null),
    ('conversations', 'kept', 0, 'the other person''s chat; removed by the chat clean-up once they delete it (S1-E9-04)'),
    ('email_outbox', 'delete', 1, null),
    ('email_unsubscribe_keys', 'delete', 1, null),
    ('exports', 'delete', 1, null),
    ('finished_thanks', 'delete', 1, null),
    ('follows_stories', 'delete', 1, null),
    ('follows_users', 'own_step', 0, 'deleted both ways: whom the person followed and who followed them'),
    ('forum_post_revisions', 'own_step', 0, 'deleted with the account''s posts, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'words erased unless under an open case; the post keeps its number as a "Post deleted" marker so the thread''s numbering stays'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'deleted when nobody else posted in it; otherwise kept for the other people''s replies, its starter shown as a deleted account'),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
    ('member_last_active', 'delete', 1, null),
    ('messages', 'own_step', 0, 'the person''s own messages are deleted, unless reported and still held (S1-E9-02)'),
    ('moderator_mail_messages', 'kept', 0, 'a moderation record, purged a year after the thread was last updated (docs/retention.md)'),
    ('moderator_mail_threads', 'kept', 0, 'a moderation record, purged a year after it was last updated (docs/retention.md)'),
    ('notification_email_settings', 'delete', 1, null),
    ('notifications', 'delete', 1, null),
    ('parental_consents', 'delete', 1, null),
    ('picture_checks', 'own_step', 0, 'deleted unless a case or an authority''s order keeps the picture'),
    ('quote_cards', 'delete', 1, null),
    ('rate_limit_events', 'delete', 1, null),
    ('reading_habits', 'delete', 1, null),
    ('reading_list_stories', 'delete', 1, null),
    ('reading_lists', 'delete', 2, null),
    ('reading_minutes', 'delete', 1, null),
    ('reading_positions', 'delete', 1, null),
    ('reading_preferences', 'delete', 1, null),
    ('reading_settings', 'delete', 1, null),
    ('remembered_places', 'delete', 1, null),
    ('report_detail_requests', 'kept', 0, 'part of a report, kept as long as the report and its case (docs/retention.md)'),
    ('reports', 'kept', 0, 'a moderation record, kept as long as its case (docs/retention.md, OPEN)'),
    ('space_join_notes', 'delete', 1, null),
    ('space_members', 'delete', 1, null),
    ('space_blocks', 'kept', 0, 'keeps the space safe after the moderator who blocked leaves, shown as a deleted account; deleted with the space or with the blocked account'),
    ('space_moderation_log', 'kept', 0, 'a record of moderation in the space, kept while the space exists, the moderator shown as a deleted account'),
    ('spaces', 'kept', 0, 'the space stays for its members, its owner shown as a deleted account (a question for Robert, FORUMS-2a)'),
    ('statements_of_reasons', 'kept', 0, 'a moderation record, kept 6 months after the decision and as long as its case (DSA art. 17)'),
    ('stories', 'own_step', 0, 'deleted unless the story or one of its chapters is under an open case'),
    ('story_archives', 'kept', 0, 'the archive of an unused account''s stories, kept story_archive_years so the writer can bring them back (ARCHIVE-1)'),
    ('story_bible_entries', 'delete', 1, null),
    ('story_bible_sections', 'delete', 2, null),
    ('story_character_fields', 'delete', 1, null),
    ('story_character_relationships', 'delete', 1, null),
    ('story_characters', 'delete', 2, null),
    ('story_events', 'delete', 1, null),
    ('story_ideas', 'delete', 1, null),
    ('story_likes', 'delete', 1, null),
    ('story_marketing', 'delete', 1, null),
    ('story_plan_acts', 'delete', 2, null),
    ('story_plans', 'delete', 3, null),
    ('story_series', 'delete', 2, null),
    ('story_series_stories', 'delete', 1, null),
    ('story_series_item_uses', 'delete', 1, null),
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null);
$$;

-- ---------------------------------------------------------------------------------------------
-- 10. Reader view settings for one book: its series items included (PREMIUM-2b)
-- ---------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION "public"."story_plan_visibility"("story_slug" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  target_story_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your settings.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_planned_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  return jsonb_build_object(
    'outcome', 'ok',
    'areas', (select to_jsonb(story_plans.public_areas) from public.story_plans
              where story_plans.story_id = target_story_id),
    'items', coalesce((
      select jsonb_object_agg(item.id, jsonb_build_object('is_private', item.is_private,
          'show_from', (select chapters.code from public.chapters
                        where chapters.id = item.show_from and chapters.deleted_at is null)))
      from (
        select id, is_private, show_from_chapter_id as show_from from public.book_characters(target_story_id)
        union all
        select id, is_private, show_from_chapter_id from public.book_relationships(target_story_id)
        union all
        select id, is_private, null from public.book_bible_sections(target_story_id)
        union all
        select id, is_private, show_from_chapter_id from public.book_bible_entries(target_story_id)
        union all
        select id, is_private, show_from_chapter_id from public.story_events where story_id = target_story_id
      ) as item), '{}'::jsonb),
    'sheet_parts', coalesce((
      select jsonb_object_agg(characters.id, to_jsonb(characters.public_sheet_parts))
      from public.book_characters(target_story_id) as characters), '{}'::jsonb),
    'chapters', coalesce((
      select jsonb_agg(jsonb_build_object('code', chapters.code, 'position', chapters.position,
          'title', chapters.draft_title) order by chapters.position)
      from public.chapters
      where chapters.story_id = target_story_id and chapters.deleted_at is null), '[]'::jsonb));
end;
$$;

CREATE OR REPLACE FUNCTION "public"."set_character_public_parts"("character_id" "uuid", "parts" "text"[]) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  target_story_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your settings.' using errcode = 'insufficient_privilege';
  end if;
  if public.my_plan_item_kind(character_id) is distinct from 'character' then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  select story_id into target_story_id from public.story_characters where id = character_id;
  -- Every part is a group or one of this story's own fields.
  if exists (
    select 1 from unnest(coalesce(parts, '{}')) as part
    where part not in ('basics', 'look_and_voice', 'inside', 'in_the_story', 'notes')
      and not exists (select 1 from public.story_character_fields as fields
                      where fields.id::text = part
                        -- A series character may show the own fields of any book that uses it (PREMIUM-2b).
                        and (fields.story_id = target_story_id or fields.story_id in (
                          select uses.story_id from public.story_series_item_uses as uses
                          where uses.item_kind = 'character' and uses.item_id = set_character_public_parts.character_id)))) then
    raise exception 'Unknown part of a character sheet.' using errcode = 'check_violation', hint = 'unknown_part';
  end if;
  update public.story_characters
  set public_sheet_parts = array(select distinct part from unnest(coalesce(parts, '{}')) as part order by part)
  where id = character_id;
  return jsonb_build_object('outcome', 'ok');
end;
$$;
