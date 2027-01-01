/*
 * Migration: the story page says how many readers have the story in their library (S1-E20-02;
 * epic S1-E20, board R4-SmallNumbers, approved by Robert, 31 Dec 2026).
 *
 * Why: the line of facts under a story ends with "In 21 libraries", so a visitor sees that people
 * read and keep it. The page shows the number from the first one on.
 * What it does:
 * - story_library_total(): counts the readers who have the story, in any of its languages, on a
 *   shelf of their library. A reader counts once. The writer and deleted accounts don't count.
 * - get_story_page(): its 'stats' get 'libraries'. Nothing else in it changes.
 * Nothing new is stored, and no answer says who the readers are: library_entries stays private to
 * each reader (S1-E4-03), and the function can't be called from outside the database.
 * Who calls it: get_story_page(), for StoryFactsLine on the website. The apps leave a field they
 * don't know aside.
 * Errors: none of its own.
 * Undo: create get_story_page() again without 'libraries', then drop story_library_total().
 * Tested in: supabase/tests/database/756-story-library-total.test.sql.
 */

-- Step 1: the total. It reads rows that only their own reader may see, so it gives back a number
-- and nobody outside the database may call it.
create or replace function public.story_library_total(target_story_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(distinct library_entries.user_id)::integer
  from public.library_entries
  join public.stories on stories.id = library_entries.story_id
  join public.profiles on profiles.id = library_entries.user_id
  where library_entries.story_id in (select public.story_family_ids(target_story_id))
    and library_entries.user_id <> stories.user_id
    and profiles.deleted_at is null;
$$;

comment on function public.story_library_total(uuid) is
  'Internal: how many readers have a story, in any of its languages, in their library; without the writer and deleted accounts (S1-E20-02).';

revoke all on function public.story_library_total(uuid) from public, anon, authenticated;

-- Step 2: the story page answers with it.
create or replace function public.get_story_page(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story public.stories;
  caller_id uuid := (select auth.uid());
  is_owner boolean;
begin
  -- Step 1: the story, if it exists and isn't deleted.
  select * into story from public.stories where stories.slug = story_slug and stories.deleted_at is null;
  if not found then
    return null;
  end if;
  is_owner := caller_id is not null and caller_id = story.user_id;
  -- S1-E11-08: a hidden title or cover is masked for readers.
  story := public.story_as_shown(story);

  -- Step 2: readers see it only while a chapter is readable, if their age allows the rating
  -- (rule 18), no moderator hid it and neither side blocks the other (S1-E5-05).
  if not is_owner then
    if not public.story_has_readable_chapter(story.id) then
      return null;
    end if;
    -- CALM-9m: a visitor who isn't logged in also opens an 18+ story's page.
    if not public.visitor_may_open_rating(story.rating) then
      return null;
    end if;
    if public.is_moderated_away('story', story.id) then
      return null;
    end if;
    if public.is_blocked_with(story.user_id) then
      return null;
    end if;
    -- COUNTRY-3: a story hidden in the reader's country (COUNTRY-1) still answers here, so the
    -- book page opens and search engines read it; 'unavailable_here' below tells the page to
    -- refuse the chapters, which get_chapter() refuses anyway.
  end if;

  -- Step 3: the page, with the real author of a classic, else the writer's pen name or
  -- username, and never the user ID.
  return jsonb_build_object(
    'id', story.id,
    'slug', story.slug,
    'title', story.title,
    'blurb', story.blurb,
    'language_code', story.language_code,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'tags', coalesce((
      select jsonb_agg(tags.name order by story_tags.created_at)
      from public.story_tags join public.tags on tags.id = story_tags.tag_id
      -- CMS-1e: readers see only approved tags; a waiting one shows only in the writer's settings.
      where story_tags.story_id = story.id and tags.status = 'approved'), '[]'::jsonb),
    -- APPS-3d: the story's moods (MOODS-1, at most two) with their names, in the list's order.
    'moods', coalesce((
      select jsonb_agg(jsonb_build_object('slug', moods.slug, 'name_en', moods.name_en,
        'name_ro', moods.name_ro, 'names', public.names_by_language(moods.name_en, moods.name_ro, moods.names))
        order by moods.position)
      from public.moods where moods.slug = any (story.mood_slugs)), '[]'::jsonb),
    -- S1-E11-105: the prompt the story was started from, for its tag; null without one.
    'writing_prompt', public.story_prompt_json(story),
    'completion_status', story.completion_status,
    -- CALM-6: "of N" only while a last chapter is marked, and the next scheduled chapter.
    'last_chapter_number', public.story_last_chapter_number(story.id),
    'next_chapter', public.next_chapter_json(story.id),
    'comments_enabled', story.comments_enabled,
    -- CALM-8: the end of a running pause of new comments; null when none runs or it has passed.
    'comments_paused_until', public.running_comment_pause(story),
    'cover', jsonb_build_object('kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'labels', jsonb_build_object('rating', story.rating, 'is_fan_fiction', story.is_fan_fiction,
      'is_parody', story.is_parody, 'deals_with_abuse_or_coercion', story.deals_with_abuse_or_coercion,
      'content_note', story.content_note, 'ai_disclosure', story.ai_disclosure,
      'ai_undisclosed_labelled', story.ai_undisclosed_labelled_at is not null,
      -- MATURE-1: an Adult work staff flagged as mature content (boards B23, B23b).
      'mature_content', story.mature_content and story.rating = '18_plus'),
    -- MATURE-1: null, or what the frosted mature gate asks first: answer, age_check or log_in.
    -- Never for the owner; the chapters' text waits in get_chapter() as well.
    'mature_gate', public.mature_gate_for(story),
    -- HISTDOC-1 (board B25): null, or the historical document's year, per-work line and the
    -- acceptance text version, for the gate, the context note and the side note.
    'historical_document', public.historical_document_json(story),
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', profiles.handle, 'bio', public.bio_for_caller(profiles),
        'classic_author', public.story_classic_author(story.id))
      from public.profiles where profiles.id = story.user_id),
    'first_published_at', story.first_published_at,
    'last_chapter_published_at', story.last_chapter_published_at,
    'is_public', public.story_has_readable_chapter(story.id),
    -- TRANSLATE-1a: a reader of a later edition sees every chapter of the story, in order.
    'chapters', case when story.edition_of_story_id is not null and not is_owner
      then public.edition_page_chapters(story.id, story.edition_of_story_id)
      else public.story_page_chapters(story.id, is_owner) end,
    'editions', public.story_editions_json(story),
    'edition', public.story_edition_json(story),
    'is_owner', is_owner,
    -- COUNTRY-3: true when the story is hidden in the reader's country; never for the owner.
    'unavailable_here', not is_owner
      and public.story_hidden_here(story.hidden_in_countries, story.user_id),
    -- GAPS-15: the "In the app only" notice (S1-E3-08), only once the apps exist.
    'app_only', public.story_app_only_applies(story.is_app_only),
    'stats', jsonb_build_object(
      -- BOOKS-B2 (board B01, Robert's "As drawn on the canvas", 24 Nov 2026): the reads total is
      -- public, and the likes are the story's own Likes (story_likes), not its chapters'.
      'reads', public.story_read_total(story.id),
      'likes', public.story_like_total(story.id),
      'comments', public.story_comment_total(story.id),
      -- S1-E20-02: how many readers have it in their library, a total and never who.
      'libraries', public.story_library_total(story.id))
  );
end;
$$;
