/*
 * Migration: the prompt's tag on a story, and the stories of a prompt (S1-E11-105; epic S1-E11).
 * Database group 1: functions only. No table changes; the short names came with S1-E11-104.
 *
 * Why: "Write from this prompt" tied a story to its prompt, but nobody saw it. Robert, 24 Dec 2026,
 * 13:07 UTC: "if they press on start from there, then they get a tag for that prompt, and then it
 * will be showing in that specific weekly challenge place."
 * What changes:
 *   1. get_story_page() carries the story's prompt with its short names, for the tag.
 *   2. prompt_stories() gives the stories written from a prompt, newest first. Which stories a
 *      reader may see is decided in one place, prompt_story_ids(), which asks listed_story_ids(),
 *      the check behind every public list. The page of every prompt (S1-E11-107) uses it too.
 *   3. The writer can see the prompt of their own story and take the tag off.
 * Personal data: none new. Who calls the functions: src/features/hub/api/promptStories.ts and
 * src/features/reading/api/storyPage.ts. Tests: 688-prompt-tag-and-stories.test.sql.
 */

-- 1. The tag --------------------------------------------------------------------------------------

/**
 * story_prompt_json: the prompt a story was started from, as its tag needs it.
 *
 * @param story - the story
 * @returns the prompt's ID, its kind and its short names by language, or null when the story has no
 *   prompt or staff deleted the prompt. Another language of a story carries the story's prompt.
 * Errors: none. Who calls it: get_story_page() and my_story_prompt().
 */
create function public.story_prompt_json(story public.stories)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('prompt_id', prompts.id, 'prompt_kind', prompts.prompt_kind,
    'names', prompts.tag_names)
  from public.writing_prompts as prompts
  where prompts.deleted_at is null and prompts.id = coalesce(story.writing_prompt_id,
    (select written.writing_prompt_id from public.stories as written
      where written.id = story.edition_of_story_id));
$$;
comment on function public.story_prompt_json(public.stories) is
  'Internal: the prompt a story was started from, with its short names, for the tag on the story page (S1-E11-105).';
revoke all on function public.story_prompt_json(public.stories) from public, anon, authenticated;

/**
 * get_story_page: the public story page (S1-E3-05). New in S1-E11-105: writing_prompt, the prompt
 * the story was started from, or null. Nothing else changes.
 */
create or replace function public.get_story_page(story_slug text)
returns jsonb
language plpgsql
stable security definer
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
      'comments', public.story_comment_total(story.id))
  );
end;
$$;

-- 2. The stories of a prompt ----------------------------------------------------------------------

/**
 * prompt_story_ids: the stories written from a prompt that this reader may see. The one place that
 * decides it, for the row on the Writers' hub and for the page of every prompt (S1-E11-107).
 *
 * @param target_prompt_id - the prompt
 * @returns story IDs in no order: published and public, not deleted, removed, hidden or restricted by
 *   moderators, not above the reader's rating (CLAUDE.md rule 18), not across a block (rule 6) and
 *   not hidden in the reader's country (COUNTRY-1). A story in several languages is there once, in
 *   this reader's edition.
 * Errors: none. Who calls it: prompt_stories(). What it calls: listed_story_ids().
 */
create function public.prompt_story_ids(target_prompt_id uuid)
returns table (story_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  select listed.story_id
  from public.listed_story_ids('new', null, null, null, null, null, array(
    select stories.id from public.stories where stories.writing_prompt_id = target_prompt_id
    union
    -- The other languages of those stories, because the list shows the reader's own edition.
    select editions.id from public.stories as editions
    join public.stories as written on written.id = editions.edition_of_story_id
    where written.writing_prompt_id = target_prompt_id)) as listed;
$$;
comment on function public.prompt_story_ids(uuid) is
  'Internal: which stories written from a prompt this reader may see, by the rules of every public list (S1-E11-105).';
revoke all on function public.prompt_story_ids(uuid) from public, anon, authenticated;

/**
 * prompt_stories: the row of stories written from a prompt, newest first.
 *
 * @param prompt_id - the prompt; one that hasn't started, or that staff deleted, has no row
 * @param page_size - how many cards, 1 to 21 (a row shows 20; one more says there are more)
 * @returns {"total": 3, "stories": [card, …]}, the cards of story_card_json()
 * Errors: none. Flow: PromptStories (the Writers' hub) → usePromptStories → this function.
 */
create function public.prompt_stories(prompt_id uuid, page_size integer default 21)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with seen as (
    -- Step 1: the stories this reader may see, if the prompt is one the site shows.
    select stories.id, stories.first_published_at, stories.slug
    from public.writing_prompts as prompts
    cross join lateral public.prompt_story_ids(prompts.id) as listed
    join public.stories on stories.id = listed.story_id
    where prompts.id = prompt_stories.prompt_id and prompts.deleted_at is null
      and prompts.starts_on <= public.romania_today()
  ),
  shown as (
    -- Step 2: the newest of them.
    select seen.* from seen
    order by seen.first_published_at desc nulls last, seen.slug
    limit least(greatest(coalesce(page_size, 21), 1), 21)
  )
  -- Step 3: their cards, and how many there are in all.
  select jsonb_build_object('total', (select count(*) from seen),
    'stories', coalesce((select jsonb_agg(public.story_card_json(shown.id)
      order by shown.first_published_at desc nulls last, shown.slug) from shown), '[]'::jsonb));
$$;
comment on function public.prompt_stories(uuid, integer) is
  'The stories written from a prompt that this reader may see, newest first, with their number (S1-E11-105).';
revoke all on function public.prompt_stories(uuid, integer) from public, anon;
grant execute on function public.prompt_stories(uuid, integer) to authenticated;

-- 3. The writer's own story -----------------------------------------------------------------------

/**
 * my_story_prompt: the prompt of the caller's own story, for its settings.
 *
 * @param story_slug - the story
 * @returns story_prompt_json(), or null when the story isn't the caller's or has no prompt of its
 *   own (another language of it has none: the tag comes off in the first one's settings)
 * Errors: none. Flow: StoryPromptField (story settings) → useStoryPrompt → this function.
 */
create function public.my_story_prompt(story_slug text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.story_prompt_json(stories) from public.stories
  where stories.slug = story_slug and stories.user_id = (select auth.uid())
    and stories.deleted_at is null and stories.writing_prompt_id is not null;
$$;
comment on function public.my_story_prompt(text) is
  'The prompt the caller''s own story was started from, or null (S1-E11-105).';
revoke all on function public.my_story_prompt(text) from public, anon;
grant execute on function public.my_story_prompt(text) to authenticated;

/**
 * leave_story_prompt: the writer takes the prompt's tag off their own story. The story leaves the
 * prompt's row and its number of writers; nothing else about it changes.
 *
 * @param story_slug - the story
 * @returns true when the tag came off, false when the story isn't the caller's or had none
 * Errors: insufficient_privilege for a signed-out caller. Flow: as my_story_prompt().
 */
create function public.leave_story_prompt(story_slug text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed_rows integer;
begin
  if (select auth.uid()) is null then
    raise exception 'Log in to change a story.' using errcode = 'insufficient_privilege';
  end if;
  update public.stories set writing_prompt_id = null
  where stories.slug = story_slug and stories.user_id = (select auth.uid())
    and stories.deleted_at is null and stories.writing_prompt_id is not null;
  get diagnostics changed_rows = row_count;
  return changed_rows = 1;
end;
$$;
comment on function public.leave_story_prompt(text) is
  'The writer takes a prompt''s tag off their own story (S1-E11-105).';
revoke all on function public.leave_story_prompt(text) from public, anon;
grant execute on function public.leave_story_prompt(text) to authenticated;
