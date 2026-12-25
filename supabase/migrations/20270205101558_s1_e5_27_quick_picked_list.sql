/*
 * Migration: "Picked for you" and a member's library open quickly (bug fix S1-E5-27, 25 Dec 2026).
 *
 * Why: listed_story_ids() asked list_holds_story() about every story in the library, one by one,
 * for these two lists. On 25 Dec 2026, with 23,000 stories, "Picked for you" took 2.7 to 2.9
 * seconds, even for a visitor, who has picked nothing. The library on a member's page took over 3
 * seconds, the limit for a visitor, and failed.
 *
 * What it does: listed_story_ids() looks up once what the member picked, or whose library it is,
 * and tests the whole set of stories against that, as SPEED-1 did for the other lists. When there
 * is nothing to find it answers at once. The rules in words stay in list_holds_story(), and the
 * tests hold the two to each other. Every rule about who may see a story is as it was.
 *
 * library_is_open_to() now holds every rule about who sees a library, in one place, for the page,
 * the list and the rule in words alike.
 *
 * What it does not touch: no table, index, trigger, policy or grant.
 * Tested in: supabase/tests/database/699-quick-picked-list.test.sql.
 */

/*
 * library_is_open_to(): whether this person sees someone's library shelves.
 *
 * As in S1-E13-01, with these rules kept here, in one place:
 *   - a block in either direction shuts the library (CLAUDE.md rule 6);
 *   - a profile that moderators hid or removed shows no library;
 *   - "Everyone" counts only while the owner is known to be 18 or over (Robert, 4 Dec 2026, board
 *     J03; the same rule as reading_list_is_public()). Under 18 or of unknown age, that choice
 *     opens it to nobody; "People I follow" works at every age.
 * Inputs: the owner's profile, and the person looking (null for a visitor).
 * Returns: true or false. Errors: none.
 * Flow: listed_story_ids() and list_holds_story() for 'reader_library'; get_writer_profile().
 */
create or replace function public.library_is_open_to(owner public.profiles, viewer_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    -- The owner always sees their own.
    when viewer_id is not null and viewer_id = owner.id then true
    when public.is_moderated_away('profile', owner.id) then false
    when exists (
      select 1 from public.blocks
      where (blocks.user_id = owner.id and blocks.blocked_user_id = viewer_id)
         or (blocks.user_id = viewer_id and blocks.blocked_user_id = owner.id)) then false
    else case owner.library_visible_to
      when 'everyone' then public.message_age_group(owner) = 'adult'
      when 'people_i_follow' then exists (
        select 1 from public.follows_users
        where follows_users.user_id = owner.id and follows_users.followed_user_id = viewer_id)
      else false
    end
  end;
$$;

/*
 * listed_story_ids(): as in SPEED-1, with 'picked' and 'reader_library' tested as a set.
 *
 * Inputs: the list's kind and key, the category, completion and language filters (null: any), the
 *   stories a search found by meaning, and only_story_ids: null for the whole list, or the only
 *   stories to look at (every rule still applies to them).
 * Returns: one row for each story in the list that this reader may see, in no order.
 * Errors: none of its own.
 * Who it allows: nobody calls it directly; the database's own list functions do.
 * plan_cache_mode: each kind of list needs its own plan, so Postgres plans every call.
 */
create or replace function public.listed_story_ids(
  list_kind text, list_key text, category_slug text, completion public.completion_status,
  language text, meaning_story_ids uuid[] default null, only_story_ids uuid[] default null)
returns table (story_id uuid)
language plpgsql
stable
security definer
set search_path to ''
set plan_cache_mode to force_custom_plan
rows 5000
as $$
declare
  caller_id uuid := (select auth.uid());
  -- The ratings this caller may see, from rating_allows() itself, asked once per rating.
  allowed_ratings public.story_rating[] := array(
    select rating from unnest(enum_range(null::public.story_rating)) as rating
    where public.rating_allows(rating));
  -- Everyone the caller blocked or who blocked the caller (CLAUDE.md rule 6).
  blocked_ids uuid[] := array(
    select blocks.blocked_user_id from public.blocks where blocks.user_id = caller_id
    union
    select blocks.user_id from public.blocks where blocks.blocked_user_id = caller_id);
  is_search boolean := list_kind = 'search';
  -- GAPS-6: a reading list's ID, so its few stories are found through the list's own index
  -- instead of asking every story whether it is in the list. Null for every other list.
  reading_list_id uuid := case
    when list_kind = 'reading_list'
      and list_key ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    then list_key::uuid end;
  -- MARKETS-2c: the language filter as a list of codes ("sv,en"), or null for every language.
  wanted_languages text[] := case when language is not null then string_to_array(language, ',') end;
  -- COUNTRY-1: where the reader is, read once for the whole list (null when unknown).
  reader_country text := public.viewer_country();
  -- SPEED-1: what the list's key stands for, looked up once instead of once for each story.
  wanted_tag_id uuid := case when list_kind = 'tag' then public.tag_for_name(list_key) end;
  wanted_writer_id uuid := case when list_kind = 'writer'
    then (select profile.id from public.profile_for_handle(list_key) as profile) end;
  -- A key that isn't an author's ID stays null, so the list is empty (list_holds_story()).
  wanted_author_id uuid := case
    when list_kind = 'classic_author'
      and list_key ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(:[a-z_]+)?$'
    then split_part(list_key, ':', 1)::uuid end;
  -- S1-E5-27: the categories and topics this member picked at sign-up or in Settings.
  picked_category_ids uuid[] := case when list_kind = 'picked' then array(
    select likes.category_id from public.reading_preferences as likes
    where likes.user_id = caller_id and likes.preference_kind = 'read') end;
  picked_tag_ids uuid[] := case when list_kind = 'picked' then array(
    select likes.tag_id from public.reading_preferences as likes
    where likes.user_id = caller_id and likes.preference_kind = 'topic') end;
  -- S1-E5-27: whose library is asked for, or null when there is no such person or they don't let
  -- this reader see it.
  library_owner_id uuid := case when list_kind = 'reader_library' then (
    select owner.id from public.profile_for_handle(list_key) as owner
    where public.library_is_open_to(owner, caller_id)) end;
  -- Rising: a writer whose first story came out after this moment.
  rising_since timestamptz := now() - make_interval(
    days => coalesce(public.setting_value('rising_writer_days') #>> '{}', '90')::integer);
  search_terms tsquery;
  search_pattern text;
begin
  -- Step 0 (S1-E5-27): nothing picked (a visitor never has), or no library this reader may see:
  -- the list is empty, and no story has to be read to know it.
  if (list_kind = 'picked' and cardinality(picked_category_ids || picked_tag_ids) = 0)
     or (list_kind = 'reader_library' and library_owner_id is null) then
    return;
  end if;

  -- Step 1: for a search, the stories that answer it, found through the two indexes.
  if is_search then
    if char_length(public.search_fold(list_key)) < 2 then
      return;
    end if;
    search_terms := public.search_query(list_key);
    search_pattern := public.search_like_pattern(list_key);
  end if;

  -- Step 2: the list, with each rule as a join or a test on the whole set.
  return query
  select stories.id
  from public.stories
  join public.categories on categories.id = stories.category_id
  where stories.deleted_at is null
    -- SPEED-1: only these stories, when the caller named them.
    and (only_story_ids is null or stories.id = any (only_story_ids))
    -- At least one published chapter that moderators haven't removed (story_has_readable_chapter()).
    and exists (
      select 1 from public.chapters
      where chapters.story_id = stories.id
        and chapters.status = 'published'
        and chapters.deleted_at is null
        -- TRANSLATE-1a: a translated chapter counts only while its original can be read.
        and (chapters.translation_of_chapter_id is null
             or public.chapter_is_readable(chapters.translation_of_chapter_id))
        and not exists (
          select 1 from public.moderated_items
          where moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id
            and moderated_items.restored_at is null))
    -- The story itself isn't removed or hidden by moderators (is_moderated_away()).
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.item_type = 'story' and moderated_items.item_id = stories.id
        and moderated_items.restored_at is null)
    -- S1-E8-11: a class-only story is in no public list, only on its class's page.
    and (not stories.class_only or stories.user_id = caller_id)
    -- NEW-1: unlisted stories are in no public list, only in libraries (story_listing_allows()).
    -- A public story always passes, so that common case is answered without the function.
    and (stories.visibility = 'public' or public.story_listing_allows(stories, list_kind))
    -- S1-E11-08: a restricted story still opens, but no list promotes it.
    and (list_kind in ('library', 'reader_library', 'writer', 'reading_list')
         or stories.user_id = caller_id
         or not exists (
           select 1 from public.story_restrictions
           -- TRANSLATE-1a: a restriction on the story holds for its other languages too.
           where story_restrictions.story_id in (stories.id, stories.edition_of_story_id)
             and story_restrictions.lifted_at is null))
    -- CLAUDE.md rules 18 and 6: the rating, and blocks, unless it is the caller's own story.
    and (stories.user_id = caller_id
         or (stories.rating = any (allowed_ratings) and not (stories.user_id = any (blocked_ids))))
    -- COUNTRY-1: not in a country where it is hidden, in every list, the Library included; the
    -- writer still sees their own. A story hidden nowhere passes on the first test.
    and (cardinality(stories.hidden_in_countries) = 0
         or stories.user_id = caller_id
         or reader_country is null
         or not (reader_country = any (stories.hidden_in_countries)))
    -- GAPS-6: for a reading list, only the stories in it are looked at.
    and (list_kind <> 'reading_list' or stories.id in (
          select entries.story_id from public.reading_list_stories as entries
          where entries.list_id = reading_list_id))
    and (category_slug is null or categories.slug = category_slug)
    and (completion is null or stories.completion_status = completion)
    -- MARKETS-2c: one language or several (the languages someone reads).
    and (wanted_languages is null or stories.language_code = any (wanted_languages))
    -- TRANSLATE-1a: a story in several languages is listed once, in this reader's edition
    -- (handoff, "Shelves and search"). A story in one language is answered by the first line,
    -- through the index, without the function.
    and (list_kind in ('library', 'reader_library', 'reading_list')
         or (stories.edition_of_story_id is null and not exists (
               select 1 from public.stories as editions
               where editions.edition_of_story_id = stories.id and editions.deleted_at is null))
         or stories.id = public.best_edition_id(
              coalesce(stories.edition_of_story_id, stories.id), wanted_languages))
    -- The list's own rule. list_holds_story() is the rule in words; the lists below that can be
    -- long say the same as a join or a test on the whole set (SPEED-1), and pgTAP 565 checks that
    -- both agree. The rest still ask list_holds_story(), after a cheap test where there is one.
    and (
      list_kind in ('updated', 'new', 'popular')
      or (list_kind = 'completed' and stories.completion_status = 'completed')
      or (list_kind = 'classics' and stories.classic_author_id is not null)
      or (list_kind = 'category' and categories.slug = list_key)
      or (list_kind = 'trending' and stories.id in (
            select scored.story_id from public.story_scores as scored where scored.score > 0))
      or (list_kind = 'rising' and stories.user_id in (
            select earlier.user_id from public.stories as earlier
            where earlier.deleted_at is null
            group by earlier.user_id
            having min(earlier.first_published_at) >= rising_since))
      or (list_kind = 'tag' and stories.id in (
            select tagged.story_id from public.story_tags as tagged where tagged.tag_id = wanted_tag_id))
      or (list_kind = 'writer' and stories.user_id = wanted_writer_id)
      or (list_kind = 'following' and stories.user_id in (
            select follows.followed_user_id from public.follows_users as follows
            where follows.user_id = caller_id))
      or (list_kind = 'library' and stories.id in (
            select entries.story_id from public.library_entries as entries
            where entries.user_id = caller_id and entries.shelf::text = list_key))
      or (list_kind = 'classic_author' and stories.classic_author_id = wanted_author_id
          and public.list_holds_story(stories, list_kind, list_key))
      or (list_kind = 'cookbooks' and stories.id in (
            select cookery.story_id from public.chapters as cookery
            where cookery.layout in ('recipe', 'how_to') and cookery.status = 'published'
              and cookery.deleted_at is null)
          and public.list_holds_story(stories, list_kind, list_key))
      or (list_kind = 'shared' and stories.id in (
            select shared.story_id from public.chapter_shares
            join public.chapters as shared on shared.id = chapter_shares.chapter_id
            where chapter_shares.shared_on > (now() at time zone 'Europe/Bucharest')::date - 7)
          and public.list_holds_story(stories, list_kind, list_key))
      -- TRANSLATE-1a: a match in any edition finds the story, whichever edition is shown.
      or (is_search and stories.id in (
            select related.id
            from public.story_search_documents as documents
            join public.stories as matched on matched.id = documents.story_id
            join public.stories as related
              on related.id = matched.id
              or related.id = matched.edition_of_story_id
              or related.edition_of_story_id = coalesce(matched.edition_of_story_id, matched.id)
            where documents.document @@ search_terms or documents.search_text like search_pattern
              -- SEARCH-2d: the stories closest in meaning, found by browse_stories(), answer the
              -- search too; every rule above still decides whether this reader sees them.
              or documents.story_id = any (meaning_story_ids)))
      -- S1-E5-27: a picked category or a picked topic, tested on the whole set.
      or (list_kind = 'picked' and (
            stories.category_id = any (picked_category_ids)
            or stories.id in (
              select tagged.story_id from public.story_tags as tagged
              where tagged.tag_id = any (picked_tag_ids))))
      -- S1-E5-27: the books on the shelves of a library that is open to this reader.
      or (list_kind = 'reader_library' and stories.id in (
            select entries.story_id from public.library_entries as entries
            where entries.user_id = library_owner_id))
      or (list_kind = 'reading_list'
          and public.list_holds_story(stories, list_kind, list_key)));
end;
$$;
