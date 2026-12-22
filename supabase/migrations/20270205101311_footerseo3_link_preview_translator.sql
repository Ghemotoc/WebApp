-- FOOTER-SEO-1, part 3: a page's title and the footer's statement name a translated classic's
-- translator ("Letters by Ion Creangă, translated by Ana Vlad"). Robert, 19 Dec 2026: a page title
-- names the work on screen, with who wrote it and, for a translation, who translated it.
--
-- What changes: get_link_preview() adds `writer.translator_name`, read from classic_works; null for
-- a member's story and for a classic in its original language. Everything else is the function as it
-- was live (supabase/schema.sql), and the grants stay as they are.
-- The story page (story_classic_author()) and the reader already show the same name, so nothing
-- new becomes public.
-- Who calls it: server/link-preview.ts (the first HTML) and
-- src/features/reading/api/storyStatement.ts (the footer), as a visitor or a member.

-- What a shared story or chapter address may show a visitor: title, writer (now with a classic's
-- translator), cover, category, tags and the footer's details. Null for a private, class-only,
-- unpublished or removed story, and for a chapter that isn't readable.
create or replace function public.get_link_preview(story_slug text, chapter_code text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  story public.stories;
  chapter public.chapters;
  chapter_part jsonb;
begin
  -- Step 1: a live story with at least one chapter published once, not hidden by a moderator.
  -- A private story is the writer's alone (NEW-1) and a class-only story is the class's
  -- (S1-E8-11): neither has a public preview (S1-E11-36).
  select * into story from public.stories
  where stories.slug = story_slug and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  -- S1-E11-08: a link preview never shows a hidden title or cover.
  story := public.story_as_shown(story);
  -- Step 2: the chapter, when the address names one; it must be readable.
  if chapter_code is not null then
    select * into chapter from public.chapters
    where chapters.code = chapter_code and chapters.story_id = story.id;
    if not found or not public.chapter_is_readable(chapter.id) then
      return null;
    end if;
    chapter_part := jsonb_build_object('code', chapter.code, 'title', chapter.published_title);
  end if;
  -- Step 3: the preview. The same details for every rating (Robert, 11 Nov 2026); only the text
  -- stays closed to visitors on 16+ and 18+ (Q6), which `hides_text` tells the caller.
  return jsonb_build_object(
    'slug', story.slug,
    'title', story.title,
    'rating', story.rating,
    'language_code', story.language_code,
    'hides_text', story.rating in ('16_plus', '18_plus'),
    -- Only a public story is for search engines; an unlisted one is shared by its link only.
    -- INDEX-16: and only when the writer's switch allows it, never under 16 (Robert, 3 and 16 Dec 2026).
    'is_listed', story.visibility = 'public'
      and public.story_writer_allows_search(story.classic_author_id, story.user_id),
    'is_app_only', public.story_app_only_applies(story.is_app_only),
    'is_hidden_somewhere', cardinality(story.hidden_in_countries) > 0,
    'blurb', story.blurb,
    -- The username links to the profile; a classic's author has none (S1-E5-06).
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', case when story.classic_author_id is null then profiles.handle end,
        -- FOOTER-SEO-1: a translated classic's translator, for the full credit in the page's title
        -- and the footer's statement; null for every other story.
        'translator_name', (select works.translator_name from public.classic_works as works
          where works.story_id = story.id))
      from public.profiles where profiles.id = story.user_id),
    'cover', jsonb_build_object(
      'kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, story.language_code),
    'tags', public.story_search_tags(story.id, story.language_code),
    'first_published_at', story.first_published_at,
    'updated_at', greatest(story.updated_at, story.last_chapter_published_at),
    'editions', public.story_public_editions(story),
    'chapter', chapter_part,
    -- 13b-2: a chapter's link shows its own card (board P02, sky); a classic's chapter, or a
    -- chapter whose card isn't drawn yet, the story's.
    'card', case
      when chapter.id is not null then coalesce(public.link_card_of('chapter', chapter.id),
                                                public.link_card_of('story', story.id))
      else public.link_card_of('story', story.id) end);
end;
$$;
