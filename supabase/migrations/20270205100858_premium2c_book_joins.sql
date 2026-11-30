/*
 * PREMIUM-2c: "What the book brings" when a book joins a series (story PREMIUM-2, "Series with
 * one shared Atlas"; Robert, 30 Nov 2026; board E41 "A book joins the series"; spec
 * https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo). PREMIUM-2b built the shared items; this step
 * lets the writer choose, item by item, what a joining book puts into the series.
 *
 * The rules (board E41):
 * - Same-name items come first, side by side: a character of the book with the same name as a
 *   series character (or a Story world entry with the same title as a series entry). Choices:
 *   Merge into one (the writer picks each line that differs), Keep both (the book's one is
 *   renamed "… (book 2)" and stays in the book), or Use the series one here (the book's notes go
 *   to Ideas, so nothing is lost).
 * - Other items: Move into the series or Keep in the book. The screen's default is to move
 *   characters and places and keep ideas.
 * - Nothing is merged or moved without this step. Storyline, chapter plans and the marketing page
 *   always stay with the book.
 * The words a choice writes (the "(book 2)" name, the idea holding the book's notes) come from the
 * screen in the writer's language, because the database holds no interface text (CLAUDE.md rule 4).
 *
 * Who calls it: src/features/atlas/api/seriesJoin.ts. What it calls: move_plan_item_to_series(),
 * require_series_premium(), repoint_book_characters() and my_live_story_id().
 */

/*
 * join_book_of_series(series_slug, story_slug): one of the caller's books in one of their series.
 * Returns the book's ID and the series' ID, or nulls when either isn't theirs or the book isn't in
 * that series. Fits in: series_join_choices(), apply_series_join().
 */
create function public.join_book_of_series(series_slug text, story_slug text,
  out book_id uuid, out target_series_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  select books.story_id, series.id
  from public.story_series as series
  join public.story_series_stories as books on books.series_id = series.id
  where series.slug = join_book_of_series.series_slug
    and series.user_id = (select auth.uid())
    and books.story_id = public.my_live_story_id(join_book_of_series.story_slug);
$$;

comment on function public.join_book_of_series(text, text) is
  'Internal: the caller''s book in the caller''s series, by addresses (PREMIUM-2c).';
revoke execute on function public.join_book_of_series(text, text) from public, anon, authenticated;

/*
 * join_same_name_characters(book_id, target_series_id): the book's own characters that share a
 * name with a series character made in another book (case and spaces ignored), each paired with
 * the earliest such series character. Returns jsonb rows { kind, book_item, series_item }.
 */
create function public.join_same_name_characters(book_id uuid, target_series_id uuid)
returns setof jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'kind', 'character',
    'book_item', jsonb_build_object('id', mine.id, 'name', mine.name, 'role', mine.role, 'sheet', mine.sheet),
    'series_item', jsonb_build_object('id', match.id, 'name', match.name, 'role', match.role,
      'sheet', match.sheet, 'book_number', match.position))
  from public.story_characters as mine
  cross join lateral (
    select theirs.id, theirs.name, theirs.role, theirs.sheet, books.position
    from public.story_characters as theirs
    join public.story_series_stories as books
      on books.story_id = theirs.story_id and books.series_id = target_series_id
    where theirs.series_id = target_series_id and theirs.story_id <> book_id
      and lower(btrim(theirs.name)) = lower(btrim(mine.name))
    order by books.position, theirs.created_at
    limit 1) as match
  where mine.story_id = book_id and mine.series_id is null
  order by mine.name;
$$;

comment on function public.join_same_name_characters(uuid, uuid) is
  'Internal: a joining book''s characters with the same name as a series character (PREMIUM-2c, board E41).';
revoke execute on function public.join_same_name_characters(uuid, uuid) from public, anon, authenticated;

/*
 * join_same_name_entries(book_id, target_series_id): the same for Story world entries, by title.
 * Returns jsonb rows { kind, book_item, series_item }.
 */
create function public.join_same_name_entries(book_id uuid, target_series_id uuid)
returns setof jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'kind', 'entry',
    'book_item', jsonb_build_object('id', mine.id, 'name', mine.title, 'body', mine.body, 'tags', to_jsonb(mine.tags)),
    'series_item', jsonb_build_object('id', match.id, 'name', match.title, 'body', match.body,
      'tags', to_jsonb(match.tags), 'book_number', match.position))
  from public.story_bible_entries as mine
  cross join lateral (
    select theirs.id, theirs.title, theirs.body, theirs.tags, books.position
    from public.story_bible_entries as theirs
    join public.story_series_stories as books
      on books.story_id = theirs.story_id and books.series_id = target_series_id
    where theirs.series_id = target_series_id and theirs.story_id <> book_id
      and lower(btrim(theirs.title)) = lower(btrim(mine.title))
    order by books.position, theirs.created_at
    limit 1) as match
  where mine.story_id = book_id and mine.series_id is null
  order by mine.title;
$$;

comment on function public.join_same_name_entries(uuid, uuid) is
  'Internal: a joining book''s Story world entries with the same title as a series entry (PREMIUM-2c, board E41).';
revoke execute on function public.join_same_name_entries(uuid, uuid) from public, anon, authenticated;

/*
 * join_other_items(book_id, same_name_ids): the book's own characters, Story world entries and
 * ideas that are not in the series and not in a same-name pair. Returns jsonb rows
 * { kind, id, name }: characters by name, then entries by title, then ideas oldest first.
 */
create function public.join_other_items(book_id uuid, same_name_ids uuid[])
returns setof jsonb
language sql
stable
security definer
set search_path = ''
as $$
  (select jsonb_build_object('kind', 'character', 'id', id, 'name', name)
   from public.story_characters
   where story_id = book_id and series_id is null and not (id = any(same_name_ids))
   order by name)
  union all
  (select jsonb_build_object('kind', 'entry', 'id', id, 'name', title)
   from public.story_bible_entries
   where story_id = book_id and series_id is null and not (id = any(same_name_ids))
   order by title)
  union all
  (select jsonb_build_object('kind', 'idea', 'id', id, 'name', body)
   from public.story_ideas
   where story_id = book_id and series_id is null
   order by created_at);
$$;

comment on function public.join_other_items(uuid, uuid[]) is
  'Internal: a joining book''s own items that have no same-name partner in the series (PREMIUM-2c, board E41).';
revoke execute on function public.join_other_items(uuid, uuid[]) from public, anon, authenticated;

/*
 * series_join_choices(series_slug, story_slug): what the screen "What <book> brings" shows (board
 * E41). Only the writer reads it.
 * Returns: { outcome: 'ok', series: { slug, name }, book: { slug, title, number },
 *   same_name: [{ kind, book_item, series_item }], others: [{ kind, id, name }] },
 *   or { outcome: 'not_found' } when the book or the series isn't the caller's, or the book is in
 *   another series.
 */
create function public.series_join_choices(series_slug text, story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  found record;
  same_name jsonb;
begin
  -- Step 1: the caller's book, in the caller's series.
  select * into found from public.join_book_of_series(series_slug, story_slug);
  if found.book_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the same-name pairs, characters first.
  select coalesce(jsonb_agg(pair), '[]'::jsonb) into same_name from (
    select pair from public.join_same_name_characters(found.book_id, found.target_series_id) as pair
    union all
    select pair from public.join_same_name_entries(found.book_id, found.target_series_id) as pair) as pairs;
  -- Step 3: the answer, with the other items left after the pairs.
  return jsonb_build_object(
    'outcome', 'ok',
    'series', (select jsonb_build_object('slug', slug, 'name', name)
               from public.story_series where id = found.target_series_id),
    'book', (select jsonb_build_object('slug', stories.slug, 'title', stories.title, 'number', books.position)
             from public.stories join public.story_series_stories as books on books.story_id = stories.id
             where stories.id = found.book_id),
    'same_name', same_name,
    'others', coalesce((select jsonb_agg(item) from public.join_other_items(found.book_id,
        array(select (pair -> 'book_item' ->> 'id')::uuid from jsonb_array_elements(same_name) as pair)) as item),
      '[]'::jsonb));
end;
$$;

comment on function public.series_join_choices(text, text) is
  'What a joining book brings: same-name pairs and its other items, for the writer''s choices (PREMIUM-2c, board E41).';
revoke execute on function public.series_join_choices(text, text) from public, anon;
grant execute on function public.series_join_choices(text, text) to authenticated;

/*
 * join_use_series_character(book_id, target_series_id, book_item_id, series_item_id): the book
 * uses the series character instead of its own. The book's details (first appearance, show from,
 * map place) go onto its use row, everything in the book that named its own character now names
 * the series one, and the book's own character is deleted.
 */
create function public.join_use_series_character(book_id uuid, target_series_id uuid,
  book_item_id uuid, series_item_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  mine public.story_characters;
begin
  select * into mine from public.story_characters where id = book_item_id;
  -- Step 1: the book's own details move onto its use of the series character.
  insert into public.story_series_item_uses (series_id, story_id, user_id, item_kind, item_id,
    first_appearance_chapter_id, show_from_chapter_id, map_x, map_y)
  values (target_series_id, book_id, mine.user_id, 'character', series_item_id,
    mine.first_appearance_chapter_id, mine.show_from_chapter_id, mine.map_x, mine.map_y)
  on conflict on constraint story_series_item_uses_one_per_book do nothing;
  -- Step 2: relationships, chapter plans and scenes name the series character now.
  perform public.repoint_book_characters(book_id, jsonb_build_object(book_item_id::text, series_item_id::text));
  -- Step 3: the book's own character goes (its picture with it).
  delete from public.story_characters where id = book_item_id;
end;
$$;

comment on function public.join_use_series_character(uuid, uuid, uuid, uuid) is
  'Internal: a joining book uses a series character in place of its own (PREMIUM-2c, board E41).';
revoke execute on function public.join_use_series_character(uuid, uuid, uuid, uuid) from public, anon, authenticated;

/*
 * join_use_series_entry(book_id, target_series_id, book_item_id, series_item_id): the same for a
 * Story world entry: the book's "show from" moves onto its use row and its own entry is deleted.
 */
create function public.join_use_series_entry(book_id uuid, target_series_id uuid,
  book_item_id uuid, series_item_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.story_series_item_uses (series_id, story_id, user_id, item_kind, item_id, show_from_chapter_id)
  select target_series_id, book_id, mine.user_id, 'entry', series_item_id, mine.show_from_chapter_id
  from public.story_bible_entries as mine where mine.id = book_item_id
  on conflict on constraint story_series_item_uses_one_per_book do nothing;
  delete from public.story_bible_entries where id = book_item_id;
$$;

comment on function public.join_use_series_entry(uuid, uuid, uuid, uuid) is
  'Internal: a joining book uses a series Story world entry in place of its own (PREMIUM-2c, board E41).';
revoke execute on function public.join_use_series_entry(uuid, uuid, uuid, uuid) from public, anon, authenticated;

/*
 * join_merge_character(series_item_id, book_item_id, picks): Merge into one. The series character
 * takes the book's value for each line the writer picked "book" ({ "role": "book",
 * "sheet.age": "book" }); every other line keeps the series value, and a line only the book has
 * is added.
 */
create function public.join_merge_character(series_item_id uuid, book_item_id uuid, picks jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  mine public.story_characters;
  merged_sheet jsonb;
  sheet_key text;
begin
  select * into mine from public.story_characters where id = book_item_id;
  -- Step 1: start from the series sheet, add the lines only the book has.
  select mine.sheet || theirs.sheet into merged_sheet
  from public.story_characters as theirs where theirs.id = series_item_id;
  -- Step 2: the lines the writer picked from the book.
  for sheet_key in select key from jsonb_each_text(coalesce(picks, '{}'::jsonb))
                   where value = 'book' and key like 'sheet.%' loop
    merged_sheet := merged_sheet || jsonb_build_object(substr(sheet_key, 7), mine.sheet -> substr(sheet_key, 7));
  end loop;
  merged_sheet := jsonb_strip_nulls(merged_sheet);
  -- Step 3: save the merged character; the role comes from the book only when picked.
  update public.story_characters
  set sheet = merged_sheet,
      role = case when picks ->> 'role' = 'book' then mine.role else role end
  where id = series_item_id;
end;
$$;

comment on function public.join_merge_character(uuid, uuid, jsonb) is
  'Internal: Merge into one: the series character takes the lines the writer picked from the book''s (PREMIUM-2c, board E41).';
revoke execute on function public.join_merge_character(uuid, uuid, jsonb) from public, anon, authenticated;

/*
 * join_merge_entry(series_item_id, book_item_id, picks): Merge into one for a Story world entry:
 * the text and the tags each come from the side the writer picked ("body", "tags").
 */
create function public.join_merge_entry(series_item_id uuid, book_item_id uuid, picks jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.story_bible_entries as theirs
  set body = case when picks ->> 'body' = 'book' then mine.body else theirs.body end,
      tags = case when picks ->> 'tags' = 'book' then mine.tags else theirs.tags end
  from public.story_bible_entries as mine
  where theirs.id = series_item_id and mine.id = book_item_id;
$$;

comment on function public.join_merge_entry(uuid, uuid, jsonb) is
  'Internal: Merge into one for a Story world entry (PREMIUM-2c, board E41).';
revoke execute on function public.join_merge_entry(uuid, uuid, jsonb) from public, anon, authenticated;

/*
 * join_same_name_choice(book_id, target_series_id, choice): applies one same-name choice.
 * choice: { kind: 'character' | 'entry', book_id, series_id, choice: 'merge' | 'keep_both' |
 *   'use_series', picks (merge), new_name (keep_both), idea_body (use_series) }.
 * Raises check_violation (not_a_pair) when the two items aren't the book's own and a series item
 * of this series made in another book with the same name (case and spaces ignored).
 */
create function public.join_same_name_choice(book_id uuid, target_series_id uuid, choice jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  item_kind text := choice ->> 'kind';
  book_item_id uuid := (choice ->> 'book_id')::uuid;
  series_item_id uuid := (choice ->> 'series_id')::uuid;
  is_pair boolean;
begin
  -- Step 1: the book's own item and a series item of the same name from another book of the series.
  select case item_kind
    when 'character' then
      exists (select 1 from public.story_characters as mine
              join public.story_characters as theirs on theirs.id = series_item_id
              where mine.id = book_item_id and mine.story_id = book_id and mine.series_id is null
                and theirs.series_id = target_series_id and theirs.story_id <> book_id
                and lower(btrim(theirs.name)) = lower(btrim(mine.name)))
    when 'entry' then
      exists (select 1 from public.story_bible_entries as mine
              join public.story_bible_entries as theirs on theirs.id = series_item_id
              where mine.id = book_item_id and mine.story_id = book_id and mine.series_id is null
                and theirs.series_id = target_series_id and theirs.story_id <> book_id
                and lower(btrim(theirs.title)) = lower(btrim(mine.title)))
    else false end into is_pair;
  if not coalesce(is_pair, false) then
    raise exception 'Those two items can''t be paired.' using errcode = 'check_violation', hint = 'not_a_pair';
  end if;
  -- Step 2: Keep both: the book's one takes the new name the screen wrote and stays in the book.
  if choice ->> 'choice' = 'keep_both' then
    if item_kind = 'character' then
      update public.story_characters set name = left(btrim(choice ->> 'new_name'), 120) where id = book_item_id;
    else
      update public.story_bible_entries set title = left(btrim(choice ->> 'new_name'), 200) where id = book_item_id;
    end if;
    return;
  end if;
  -- Step 3: Merge into one first takes the picked lines onto the series item.
  if choice ->> 'choice' = 'merge' and item_kind = 'character' then
    perform public.join_merge_character(series_item_id, book_item_id, choice -> 'picks');
  elsif choice ->> 'choice' = 'merge' then
    perform public.join_merge_entry(series_item_id, book_item_id, choice -> 'picks');
  elsif choice ->> 'choice' = 'use_series' and coalesce(btrim(choice ->> 'idea_body'), '') <> '' then
    -- Use the series one here: the book's notes become an idea in the book, so nothing is lost.
    insert into public.story_ideas (story_id, user_id, kind, body)
    values (book_id, (select auth.uid()), 'idea', left(btrim(choice ->> 'idea_body'), 1000));
  elsif choice ->> 'choice' is distinct from 'use_series' then
    raise exception 'Unknown choice.' using errcode = 'check_violation', hint = 'unknown_choice';
  end if;
  -- Step 4: either way the book now uses the series item instead of its own.
  if item_kind = 'character' then
    perform public.join_use_series_character(book_id, target_series_id, book_item_id, series_item_id);
  else
    perform public.join_use_series_entry(book_id, target_series_id, book_item_id, series_item_id);
  end if;
end;
$$;

comment on function public.join_same_name_choice(uuid, uuid, jsonb) is
  'Internal: one same-name choice when a book joins a series: merge, keep both or use the series one (PREMIUM-2c, board E41).';
revoke execute on function public.join_same_name_choice(uuid, uuid, jsonb) from public, anon, authenticated;

/*
 * apply_series_join(series_slug, story_slug, choices): "Add to the series" on "What <book>
 * brings" (board E41). Applies every choice in one go, so a refusal changes nothing.
 * choices: { same_name: [ see join_same_name_choice ], items: [{ kind, id, choice: 'move' |
 *   'keep' }] }.
 * Returns: { outcome: 'ok' } or { outcome: 'not_found' }. Raises check_violation (not_a_pair,
 * unknown_choice, not_this_book) and insufficient_privilege (premium) once premium closes for a
 * free writer who moves or merges anything.
 */
create function public.apply_series_join(series_slug text, story_slug text, choices jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  found record;
  choice jsonb;
  item_story uuid;
begin
  -- Step 1: a signed-in writer, their own book in their own series.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your Atlas.' using errcode = 'insufficient_privilege';
  end if;
  select * into found from public.join_book_of_series(series_slug, story_slug);
  if found.book_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: anything that changes the series is premium (PREMIUM-1; open to all while we test).
  if exists (select 1 from jsonb_array_elements(coalesce(choices -> 'items', '[]'::jsonb)) as one
             where one ->> 'choice' = 'move')
     or exists (select 1 from jsonb_array_elements(coalesce(choices -> 'same_name', '[]'::jsonb)) as one
                where one ->> 'choice' <> 'keep_both') then
    perform public.require_series_premium();
  end if;
  -- Step 3: the same-name pairs first, so a renamed or replaced item isn't moved twice.
  for choice in select value from jsonb_array_elements(coalesce(choices -> 'same_name', '[]'::jsonb)) loop
    perform public.join_same_name_choice(found.book_id, found.target_series_id, choice);
  end loop;
  -- Step 4: the other items the writer moves; the ones they keep need nothing.
  for choice in select value from jsonb_array_elements(coalesce(choices -> 'items', '[]'::jsonb))
                where value ->> 'choice' = 'move' loop
    item_story := public.my_series_item_home(choice ->> 'kind', (choice ->> 'id')::uuid);
    if item_story is distinct from found.book_id then
      raise exception 'That item is not in this book.' using errcode = 'check_violation', hint = 'not_this_book';
    end if;
    perform public.move_plan_item_to_series(choice ->> 'kind', (choice ->> 'id')::uuid);
  end loop;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

comment on function public.apply_series_join(text, text, jsonb) is
  'Add to the series: applies the writer''s choices for what a joining book brings, all at once (PREMIUM-2c, board E41).';
revoke execute on function public.apply_series_join(text, text, jsonb) from public, anon;
grant execute on function public.apply_series_join(text, text, jsonb) to authenticated;
