-- COOK-4e: the Cookbooks and guides shelf on Read and the cookbook chips on the genre pages
-- (boards K06 and K06b, cookbooks plan YFJRH3naopEcA5ej2SaAQG; cookbooks go live now, Robert,
-- 18 Dec 2026, 21:34 UTC, via the cookbooks thread).
--
-- What it changes:
-- 1. story_has_cookbook_chapter() says whether a book has a published recipe or how-to chapter
--    that passes the genre page's chips (Recipes, How-to, Vegetarian, Under 30 min).
-- 2. story_cookbook_kind() names a book "recipes" (a cookbook) or "steps" (a guide), as the story
--    page's contents do (lib/cookbookContents.ts, cookbookKind()).
-- 3. browse_stories() takes one more list, "cookbooks": every book with a published recipe or
--    how-to; its key holds the chips, comma-separated ("recipes,vegetarian"). Its cards also say
--    which kind of book it is (story_list_row_extras()), for the "Cookbook" or "How-to" line.
-- 4. cookbook_genre_counts() counts the books this reader may see in the four genre doors under
--    the shelf: Cookery, Crafts and making, Home and garden and Food and drink (food_writing).
-- Every reader rule stays in listed_stories(): ratings (rule 18), blocks (rule 6), moderation,
-- drafts, countries and NEW-1's unlisted stories, which no public list shows (K06: "Unlisted books
-- never appear here").
-- Who calls it: the Read page's shelf and doors and the genre pages (src/features/discovery).
-- Tests: supabase/tests/database/561-cook4e-cookbook-shelf.test.sql.

/**
 * story_has_cookbook_chapter: does a book have a published recipe or how-to chapter that passes
 * the chips asked for?
 *
 * Inputs: the book's ID and the chips as comma-separated words: recipes, how_to, vegetarian and
 *   quick (under 30 minutes); null or empty asks for any recipe or how-to.
 * Returns: true when one chapter passes every chip. Recipes and How-to are either-or (a chapter
 *   is one or the other), so with both picked either kind counts. Vegetarian takes a recipe with
 *   the vegetarian or the vegan tick; quick takes a known total time under 30 minutes, the same
 *   total the contents show (layout_fields_summary()). A word it doesn't know holds nothing.
 * Raises nothing. Where it fits: list_holds_story() ("cookbooks") and story_cookbook_kind().
 */
create or replace function public.story_has_cookbook_chapter(target_story_id uuid, wanted text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  with words as (
    select array_remove(string_to_array(replace(coalesce(wanted, ''), ' ', ''), ','), '') as list
  )
  select case
    -- Step 1: a word the list doesn't know (a changed address) holds nothing.
    when exists (
      select 1 from words cross join unnest(words.list) as word
      where word not in ('recipes', 'how_to', 'vegetarian', 'quick')) then false
    -- Step 2: one published chapter, not taken away by moderators, that passes every chip.
    else exists (
      select 1 from public.chapters cross join words
      where chapters.story_id = target_story_id
        and chapters.status = 'published'
        and chapters.deleted_at is null
        and chapters.layout in ('recipe', 'how_to')
        -- Recipes and How-to: with neither picked, both kinds count.
        and (not (words.list && array['recipes', 'how_to'])
             or (chapters.layout = 'recipe' and 'recipes' = any (words.list))
             or (chapters.layout = 'how_to' and 'how_to' = any (words.list)))
        -- Vegetarian: a recipe ticked vegetarian or vegan (vegan counts as vegetarian, COOK-4c).
        and (not ('vegetarian' = any (words.list))
             or (chapters.layout = 'recipe'
                 and coalesce(chapters.published_layout_fields -> 'diet', '[]'::jsonb)
                     ?| array['vegetarian', 'vegan']))
        -- Under 30 min: a known total below 30; a chapter without times never passes.
        and (not ('quick' = any (words.list))
             or (public.layout_fields_summary(chapters.layout, chapters.published_layout_fields)
                 ->> 'total_minutes')::numeric < 30)
        and not public.is_moderated_away('chapter', chapters.id))
  end;
$$;
comment on function public.story_has_cookbook_chapter(uuid, text) is
  'Internal: whether a book has a published recipe or how-to chapter passing the genre page''s chips (recipes, how_to, vegetarian, quick) (COOK-4e).';
revoke all on function public.story_has_cookbook_chapter(uuid, text) from public, anon, authenticated;

/**
 * story_cookbook_kind: which kind of laid-out book a story is.
 *
 * Input: the book's ID. Returns: 'recipes' when a published chapter is a recipe, 'steps' when the
 *   published laid-out chapters are all how-to guides, null for any other book (the same words as
 *   cookbookKind() on the story page).
 * Raises nothing. Where it fits: story_list_row_extras(), for the cards' "Cookbook" or "How-to".
 */
create or replace function public.story_cookbook_kind(target_story_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when public.story_has_cookbook_chapter(target_story_id, 'recipes') then 'recipes'
    when public.story_has_cookbook_chapter(target_story_id, 'how_to') then 'steps'
  end;
$$;
comment on function public.story_cookbook_kind(uuid) is
  'Internal: recipes for a book with a published recipe, steps for one with only how-to guides, else null (COOK-4e).';
revoke all on function public.story_cookbook_kind(uuid) from public, anon, authenticated;

/**
 * is_story_list_kind: the lists browse_stories() accepts; COOK-4e adds "cookbooks".
 */
create or replace function public.is_story_list_kind(list_kind text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select list_kind in ('updated', 'new', 'popular', 'rising', 'completed', 'category', 'tag',
    'following', 'writer', 'search', 'classics', 'library', 'picked', 'reader_library', 'shared', 'reading_list',
    'trending', 'classic_author', 'cookbooks');
$$;
comment on function public.is_story_list_kind(text) is
  'Internal: the story lists browse_stories() accepts (S1-E5-06, GAPS-6, AUDIT-2, AUTHOR-1a, COOK-4e).';

/**
 * list_holds_story: does a story belong to a list, before the reader's rules. COOK-4e adds
 * "cookbooks": books with a published recipe or how-to, narrowed by the chips in its key.
 */
create or replace function public.list_holds_story(target public.stories, list_kind text, list_key text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case list_kind
    when 'updated' then true
    when 'new' then true
    when 'popular' then true
    when 'rising' then (
      select min(earlier.first_published_at) from public.stories as earlier
      where earlier.user_id = target.user_id and earlier.deleted_at is null
    ) >= now() - make_interval(days => coalesce(public.setting_value('rising_writer_days') #>> '{}', '90')::integer)
    when 'completed' then target.completion_status = 'completed'
    -- AUDIT-2: Trending holds only stories the hourly job scored above 0, so a story nobody has
    -- read is never "trending".
    when 'trending' then exists (
      select 1 from public.story_scores
      where story_scores.story_id = target.id and story_scores.score > 0)
    when 'category' then exists (
      select 1 from public.categories where categories.id = target.category_id and categories.slug = list_key)
    -- CMS-1e: the tag a name stands for in any language ("fantezie" is Fantasy), approved only.
    when 'tag' then exists (
      select 1 from public.story_tags
      where story_tags.story_id = target.id and story_tags.tag_id = public.tag_for_name(list_key))
    when 'following' then exists (
      select 1 from public.follows_users
      where follows_users.user_id = (select auth.uid()) and follows_users.followed_user_id = target.user_id)
    when 'writer' then target.user_id = (select profile.id from public.profile_for_handle(list_key) as profile)
    -- S1-E5-04: the stories that answer the search term.
    when 'search' then public.story_matches_search(target, list_key)
    -- S1-E5-06: the public-domain classics.
    when 'classics' then target.classic_author_id is not null
    -- AUTHOR-1a: one author's works, and with ":<group>" one group of them (board A20's Kind filter).
    when 'classic_author' then coalesce(
      list_key ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(:[a-z_]+)?$'
      and target.classic_author_id = split_part(list_key, ':', 1)::uuid
      and (split_part(list_key, ':', 2) = ''
           or public.classic_work_kind_group(coalesce(target.edition_of_story_id, target.id))
              = split_part(list_key, ':', 2)), false)
    -- COOK-4e (boards K06 and K06b): cookbooks and guides, narrowed by the genre page's chips.
    when 'cookbooks' then public.story_has_cookbook_chapter(target.id, list_key)
    -- S1-E4-03: one shelf of the caller's own library.
    when 'library' then exists (
      select 1 from public.library_entries
      where library_entries.user_id = (select auth.uid()) and library_entries.story_id = target.id
        and library_entries.shelf::text = list_key)
    -- S1-E2-06: the caller's own likes.
    when 'picked' then exists (
      select 1 from public.reading_preferences
      where reading_preferences.user_id = (select auth.uid())
        and ((reading_preferences.preference_kind = 'read' and reading_preferences.category_id = target.category_id)
          or (reading_preferences.preference_kind = 'topic' and exists (
            select 1 from public.story_tags
            where story_tags.story_id = target.id and story_tags.tag_id = reading_preferences.tag_id))))
    -- S1-E13-01: someone's library, by their username, when they let the caller see it.
    when 'reader_library' then exists (
      select 1 from public.profile_for_handle(list_key) as owner
      join public.library_entries on library_entries.user_id = owner.id
      where library_entries.story_id = target.id
        and public.library_is_open_to(owner, (select auth.uid())))
    -- IDEAS-1e: shared at least once in the last 7 days.
    when 'shared' then public.story_shares_this_week(target.id) > 0
    -- GAPS-6: one reading list, by its ID, when the caller may see the list (their own, or a
    -- public one that moderators haven't taken away and whose owner isn't blocked either way).
    when 'reading_list' then exists (
      select 1 from public.reading_list_stories as entries
      join public.reading_lists on reading_lists.id = entries.list_id
      where entries.story_id = target.id
        and reading_lists.id::text = list_key
        and public.reading_list_is_visible(reading_lists))
    else false
  end;
$$;
comment on function public.list_holds_story(public.stories, text, text) is
  'Internal: does a story belong to a list, before the reader''s rules (S1-E5-01, GAPS-6, AUDIT-2, AUTHOR-1a, COOK-4e).';

/**
 * story_list_row_extras: the fields a story list adds to its cards. COOK-4e: the cookbooks list
 * also says which kind of book each one is ("recipes" or "steps"), for the line under the cover.
 */
create or replace function public.story_list_row_extras(list_kind text, target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('reads', public.story_read_total(target_story_id))
    || case when list_kind = 'cookbooks'
         then jsonb_build_object('cookbook_kind', public.story_cookbook_kind(target_story_id))
         else '{}'::jsonb end;
$$;
comment on function public.story_list_row_extras(text, uuid) is
  'Internal: the fields a story list adds to its cards: the reads total, on every list, and the kind of book on the cookbooks list (user story 1.8, NEWLOOK-4a, COOK-4e).';

/**
 * cookbook_genre_counts: how many books this reader may see in each genre door under the
 * Cookbooks and guides shelf (board K06: "Cookery · 264 books").
 *
 * Input: the language filter, as browse_stories() takes it (one code, several separated by
 *   commas, or null for every language), so the doors count what the genre pages list.
 * Returns: {"cookery": n, "crafts_and_making": n, "home_and_garden": n, "food_writing": n}.
 *   Every rule a list applies holds here too, because it counts listed_stories().
 * Raises nothing. Where it fits: the Read page's genre doors (CookbookDoors).
 */
create or replace function public.cookbook_genre_counts(language text default null)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with listed as (
    -- Step 1: the open list once, only the books in one of the four genres.
    select listed_rows.genre_slugs
    from public.listed_stories('updated', null, null, null, language) as listed_rows
    where listed_rows.genre_slugs && array['cookery', 'crafts_and_making', 'home_and_garden', 'food_writing']
  )
  -- Step 2: one count per door (a book in two of them counts in both).
  select jsonb_object_agg(doors.slug, (
    select count(*) from listed where listed.genre_slugs @> array[doors.slug]))
  from unnest(array['cookery', 'crafts_and_making', 'home_and_garden', 'food_writing']) as doors(slug);
$$;
comment on function public.cookbook_genre_counts(text) is
  'How many books this reader may see in each of the four genre doors under the Cookbooks and guides shelf: cookery, crafts_and_making, home_and_garden and food_writing (COOK-4e, board K06).';
revoke all on function public.cookbook_genre_counts(text) from public;
grant execute on function public.cookbook_genre_counts(text) to anon, authenticated;
