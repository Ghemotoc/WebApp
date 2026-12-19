-- COOK-4f: search finds a cookbook by an ingredient ("recipes with plums") and a guide by a
-- material or tool, using the search already built (cookbooks plan YFJRH3naopEcA5ej2SaAQG,
-- "What the reader gets" and Review finding 4: "Search by ingredient is a reader's main way in").
--
-- What it changes:
-- 1. story_layout_search_text() writes what a book's published recipe and how-to chapters are
--    found by: each chapter's title (the dish or project name, Review finding 2), its ingredients,
--    materials and tools, and the words "recipe" or "how-to" in English and Romanian, so a search
--    for "plum recipes" or "rețete cu prune" matches a cookbook that lists plums.
-- 2. story_search_text() adds that text to the words a story is found by. Everything else stays
--    as it was: search still lists only what story_feeds_search() and browse_stories() let in
--    (public, not deleted, not class-only, old enough), so unlisted and private books stay out.
-- 3. A trigger on chapters rebuilds the book's search row when a laid-out chapter is published,
--    updated, unpublished or deleted, or changes its layout or title; a trigger on moderated_items
--    does the same when staff hide, remove or restore one.
-- 4. Every book that already has a laid-out chapter gets its search row rebuilt once.
-- Only published fields count (never a draft), and a chapter moderators hid or removed adds
-- nothing (rule 6). Ratings and blocks still apply when results are listed (listed_stories()).
-- Who calls it: refresh_story_search_document() through the search triggers.
-- Tests: supabase/tests/database/562-cook4f-ingredient-search.test.sql.

/**
 * story_layout_search_text: the words a book's recipes and guides are found by.
 *
 * Input: the book's ID.
 * Returns: one text (not folded; story_search_text() folds it) holding, for each published recipe
 *   or how-to chapter that moderators haven't taken away, its title, its ingredient, material and
 *   tool names, and the kind words; null when the book has none.
 * Raises nothing. Where it fits: story_search_text(), so search_stories() and Discover's search
 *   find a cookbook by what it cooks with.
 */
create or replace function public.story_layout_search_text(target_story_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select string_agg(concat_ws(' ',
      chapters.published_title,
      -- The kind words: English and Romanian, singular and plural (search folds the accents, and
      -- the English dictionary turns "recipes" into "recip"). Not interface text: only search
      -- reads them, and the database holds no locale files (rule 4 covers what people see).
      case chapters.layout
        when 'recipe' then 'recipe recipes rețetă rețete'
        else 'how-to guide guides ghid ghiduri'
      end,
      -- Ingredients and materials name their item; a group heading ("For the dough") is left out.
      (select string_agg(row_values.value ->> 'item', ' ')
       from jsonb_array_elements(
         case when jsonb_typeof(chapters.published_layout_fields -> 'ingredients') = 'array'
              then chapters.published_layout_fields -> 'ingredients' else '[]'::jsonb end
         || case when jsonb_typeof(chapters.published_layout_fields -> 'materials') = 'array'
                 then chapters.published_layout_fields -> 'materials' else '[]'::jsonb end
       ) as row_values
       where jsonb_typeof(row_values.value) = 'object'),
      -- Tools are plain names.
      (select string_agg(tool_names.value, ' ')
       from jsonb_array_elements_text(
         case when jsonb_typeof(chapters.published_layout_fields -> 'tools') = 'array'
              then chapters.published_layout_fields -> 'tools' else '[]'::jsonb end
       ) as tool_names)
    ), ' ' order by chapters.position)
  from public.chapters
  where chapters.story_id = target_story_id
    and chapters.status = 'published'
    and chapters.deleted_at is null
    and chapters.layout in ('recipe', 'how_to')
    and chapters.published_layout_fields is not null
    and not public.is_moderated_away('chapter', chapters.id);
$$;
comment on function public.story_layout_search_text(uuid) is
  'Internal: what a book''s published recipes and guides are found by: titles, ingredients, materials, tools and the kind words (COOK-4f).';
revoke all on function public.story_layout_search_text(uuid) from public, anon, authenticated;

/**
 * story_search_text: what a story is found by, folded (S1-E5-04). COOK-4f adds the published
 * recipes' and guides' words (story_layout_search_text()); the rest is unchanged.
 */
create or replace function public.story_search_text(target_story_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select public.search_fold(concat_ws(' ',
    -- S1-E11-08: a hidden title can't be searched for.
    case when stories.title_hidden_at is null then stories.title end, stories.blurb, profiles.handle, profiles.pen_name,
    public.story_classic_author(stories.id) ->> 'name',
    (select string_agg(concat_ws(' ', tags.name,
        (select string_agg(tag_names.name, ' ') from public.tag_names where tag_names.tag_id = tags.id)), ' ')
     from public.story_tags join public.tags on tags.id = story_tags.tag_id
     where story_tags.story_id = stories.id and tags.status = 'approved'),
    -- COOK-4f: a cookbook is found by its dishes and ingredients, a guide by its materials.
    public.story_layout_search_text(stories.id)))
  from public.stories join public.profiles on profiles.id = stories.user_id
  where stories.id = target_story_id;
$$;
comment on function public.story_search_text(uuid) is 'Internal: what a story is found by, folded (S1-E5-04).';

/**
 * story_search_from_layout_chapter: rebuilds a book's search row when one of its recipe or how-to
 * chapters changes in a way search sees (COOK-4f).
 *
 * Fires: after a chapter is inserted, deleted, or updated in its status, deletion, layout, title
 *   or published fields. Only rows that are or were a recipe or how-to rebuild anything.
 * Returns: null (an after trigger). Raises nothing.
 */
create or replace function public.story_search_from_layout_chapter()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: a chapter that is laid out now, or was before the change.
  if (tg_op <> 'DELETE' and new.layout in ('recipe', 'how_to'))
     or (tg_op <> 'INSERT' and old.layout in ('recipe', 'how_to')) then
    -- Step 2: rebuild its book's row (both books, if the chapter moved).
    if tg_op <> 'DELETE' then
      perform public.refresh_story_search_document(new.story_id);
    end if;
    if tg_op <> 'INSERT' and (tg_op = 'DELETE' or old.story_id is distinct from new.story_id) then
      perform public.refresh_story_search_document(old.story_id);
    end if;
  end if;
  return null;
end;
$$;
comment on function public.story_search_from_layout_chapter() is
  'Internal: rebuilds a book''s search row when a recipe or how-to chapter changes (COOK-4f).';
revoke all on function public.story_search_from_layout_chapter() from public, anon, authenticated;

create trigger story_search_on_layout_chapter_change
  after insert or delete or update of status, deleted_at, layout, published_title,
    published_layout_fields, story_id
  on public.chapters
  for each row execute function public.story_search_from_layout_chapter();

/**
 * story_search_from_layout_moderation: rebuilds a book's search row when staff hide, remove or
 * restore one of its recipe or how-to chapters, so the chapter's ingredients leave search with it
 * (rule 6, COOK-4f).
 *
 * Fires: after a moderated_items row is inserted, deleted, or updated in its state or restore.
 * Returns: null (an after trigger). Raises nothing.
 */
create or replace function public.story_search_from_layout_moderation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed public.moderated_items;
  affected_story_id uuid;
begin
  -- Step 1: the row that changed (the old one when it was deleted).
  if tg_op = 'DELETE' then
    changed := old;
  else
    changed := new;
  end if;
  -- Step 2: only a recipe or how-to chapter changes what its book is found by.
  if changed.item_type = 'chapter' then
    select chapters.story_id into affected_story_id
    from public.chapters
    where chapters.id = changed.item_id and chapters.layout in ('recipe', 'how_to');
  end if;
  if affected_story_id is not null then
    perform public.refresh_story_search_document(affected_story_id);
  end if;
  return null;
end;
$$;
comment on function public.story_search_from_layout_moderation() is
  'Internal: rebuilds a book''s search row when staff hide, remove or restore a recipe or how-to chapter (COOK-4f).';
revoke all on function public.story_search_from_layout_moderation() from public, anon, authenticated;

create trigger story_search_on_layout_moderation
  after insert or delete or update of restored_at, state
  on public.moderated_items
  for each row execute function public.story_search_from_layout_moderation();

-- Step 4: books that already hold a laid-out chapter are found by their ingredients at once.
do $$
declare
  book record;
begin
  for book in
    select distinct chapters.story_id from public.chapters
    where chapters.layout in ('recipe', 'how_to') and chapters.deleted_at is null
  loop
    perform public.refresh_story_search_document(book.story_id);
  end loop;
end;
$$;
