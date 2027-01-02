-- S1-E3-25, S1-E3-26 and S1-E3-27: the film script layout, and the genres Song lyrics and Audio
-- drama (Robert, 31 December 2026: "build it"; boards D34, D35 and D36). One file, because all three
-- decide how a new chapter starts.
--
-- Why:
-- - A script is stored as ordinary Markdown, like a play (src/lib/chapter-script-blocks.ts), so
--   nothing about the text changes: only the layout's name 'script' is new.
-- - A writer of songs or of audio drama had no genre to choose, so readers couldn't find the work.
--   The genre also tells the editor what to show: the Verse, Chorus and Bridge buttons in a song,
--   the Sound and Music buttons in an audio drama (src/features/writing/, songParts.ts and
--   playSounds.ts). Both are open to every reader. The list grows from 173 to 175.
-- Who calls it: the editor's Layout choice (set_chapter_layout), every new chapter (the
-- chapters_start_layout trigger), the genre picker, the lists and searches by genre and
-- set_my_story_genres(). The genres' policy and grants (S1-E3-01) already cover new rows. No
-- chapter that exists changes.

-- Step 1: 'script' joins the layouts a chapter may have.
alter table public.chapters drop constraint chapters_layout_known;
alter table public.chapters add constraint chapters_layout_known
  check (layout in ('prose', 'play', 'script', 'poem', 'recipe', 'how_to'));

-- Step 2: the two genres, with their names in the ten languages.
insert into public.genres (position, group_key, slug, name_en, name_ro, minimum_rating, names) values
  (420, 'poetry', 'song_lyrics', 'Song lyrics', 'Versuri de cântece', 'all_ages',
    '{"sv": "Låttexter", "nb": "Sangtekster", "da": "Sangtekster", "de": "Songtexte", "fr": "Paroles de chansons", "es": "Letras de canciones", "it": "Testi di canzoni", "pt": "Letras de música"}'),
  (503, 'drama', 'audio_drama', 'Audio drama', 'Teatru radiofonic', 'all_ages',
    '{"sv": "Radioteater", "nb": "Hørespill", "da": "Hørespil", "de": "Hörspiele", "fr": "Fictions audio", "es": "Radioteatro", "it": "Radiodrammi", "pt": "Radioteatro"}')
on conflict (slug) do nothing;

-- Step 3: a new chapter's layout comes from the story's genres and form. Song lyrics start as a
-- poem and an Audio drama as a play, also when the story's form is another one. Screenplays start
-- as a script, and a play stays a play. A chapter that exists keeps its layout.
create or replace function public.chapters_start_layout()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  form text;
  genres text[];
  is_screenplay boolean;
begin
  -- Step 1: a chapter made as a poem (MUST-2's column) or with a layout given keeps it.
  if new.is_poem then
    new.layout := 'poem';
  elsif new.layout = 'prose' then
    -- Step 2: otherwise the story decides: its form (S1-E3-01, FORMS-1) and its genres.
    select categories.slug, stories.genre_slugs
    into form, genres
    from public.stories
    join public.categories on categories.id = stories.category_id
    where stories.id = new.story_id;
    is_screenplay := 'screenplays' = any (genres);
    -- Step 3: a story that already writes plays goes on writing plays, whatever its genre.
    if is_screenplay and exists (
      select 1 from public.chapters
      where chapters.story_id = new.story_id and chapters.layout = 'play'
        and chapters.deleted_at is null
    ) then
      is_screenplay := false;
    end if;
    new.layout := case
      when form = 'poetry' or 'song_lyrics' = any (genres) then 'poem'
      when is_screenplay then 'script'
      when form = 'plays' or 'audio_drama' = any (genres) then 'play'
      else 'prose'
    end;
  end if;
  -- Step 4: the old column follows.
  new.is_poem := new.layout = 'poem';
  return new;
end;
$$;
comment on function public.chapters_start_layout() is
  'Trigger: a new chapter''s layout comes from the story: Poetry and the Song lyrics genre a poem, the Screenplays genre a script, Plays and the Audio drama genre a play (LAYOUTS-1, S1-E3-25, S1-E3-26, S1-E3-27).';

-- Step 4: the writer may switch to and from a script.
CREATE OR REPLACE FUNCTION "public"."set_chapter_layout"("chapter_code" "text", "chapter_layout" "text") RETURNS "text"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  caller_id uuid := (select auth.uid());
  chapter public.chapters;
begin
  -- Step 1: a signed-in writer, and one of the six layouts.
  if caller_id is null then
    raise exception 'Sign in to change a chapter.' using errcode = 'insufficient_privilege';
  end if;
  if chapter_layout is null or chapter_layout not in ('prose', 'play', 'script', 'poem', 'recipe', 'how_to') then
    return 'unknown_layout';
  end if;
  -- Step 2: only their own live chapter.
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null;
  if not found then
    return 'not_found';
  end if;
  -- Step 3: recipes and how-tos are for Non-fiction stories, while the flag is on (COOK-1).
  if chapter_layout in ('recipe', 'how_to') and (
       not public.is_feature_enabled('recipe_templates')
       or not exists (select 1 from public.stories join public.categories on categories.id = stories.category_id
                      where stories.id = chapter.story_id and categories.slug = 'nonfiction_essays')) then
    return 'not_allowed';
  end if;
  update public.chapters set layout = chapter_layout, updated_at = now() where chapters.id = chapter.id;
  return 'ok';
end;
$$;
comment on function public.set_chapter_layout(text, text) is
  'Changes the caller''s own chapter''s layout: prose, play, script or poem; recipe or how_to on Non-fiction stories while recipe_templates is on (LAYOUTS-1, COOK-1, S1-E3-25).';
