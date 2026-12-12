/*
 * AUDIT-2: the home page's Trending shelf lists only stories people are reading.
 *
 * Why: the after-go-live audit (12 Dec 2026, thread AUDIT) found the landing page's Trending and
 * Completed shelves showing the same 20 classics, and Trending listing stories with 0 reads. The
 * Trending shelf asked for the 'popular' list, which holds every story; with almost no scores yet,
 * the tie-break (newest first) put the freshly loaded classics on top of both shelves.
 * What changes: a new list kind, 'trending', holds the stories the hourly ranking job
 * (S1-E5-03, story_scores) scored above 0, in the popular order (list_default_sort()'s default).
 * 'popular' stays as it was, so Discover's Popular list and its See all page keep every story.
 * Who calls it: browse_stories(list_kind => 'trending') from the home page's TrendingShelf.
 * Numbered 101054, above LEGAL's 101053 (Privacy notice 1.1), which is still waiting to merge.
 */

-- Unchanged except for the new kind, trending.
CREATE OR REPLACE FUNCTION public.is_story_list_kind(list_kind text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $$
  select list_kind in ('updated', 'new', 'popular', 'rising', 'completed', 'category', 'tag',
    'following', 'writer', 'search', 'classics', 'library', 'picked', 'reader_library', 'shared', 'reading_list',
    'trending');
$$;

comment on function public.is_story_list_kind(text) is
  'Internal: the story lists browse_stories() accepts (S1-E5-06, GAPS-6, AUDIT-2).';

-- Unchanged except for the trending branch after completed.
CREATE OR REPLACE FUNCTION public.list_holds_story(target stories, list_kind text, list_key text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $$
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
  'Internal: does a story belong to a list, before the reader''s rules (S1-E5-01, GAPS-6, AUDIT-2).';
