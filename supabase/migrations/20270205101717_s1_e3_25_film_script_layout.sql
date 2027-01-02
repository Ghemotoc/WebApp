-- S1-E3-25: the film script layout, 'script' (Robert's order of 2 January 2027: all code done).
--
-- A script is stored as ordinary Markdown, like a play (src/lib/chapter-script-blocks.ts), so
-- nothing about the text changes: only the layout's name is new. A new chapter of a story in the
-- Screenplays genre starts as a script; a play stays a play.
-- Who calls it: the editor's Layout choice (set_chapter_layout) and every new chapter (the
-- chapters_start_layout trigger). What it changes: public.chapters only.

-- Step 1: 'script' joins the layouts a chapter may have.
alter table public.chapters drop constraint chapters_layout_known;
alter table public.chapters add constraint chapters_layout_known
  check (layout in ('prose', 'play', 'script', 'poem', 'recipe', 'how_to'));

-- Step 2: a new chapter's layout comes from the story's genre and form.
create or replace function public.chapters_start_layout()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  form text;
  is_screenplay boolean;
begin
  -- Step 1: a chapter made as a poem (MUST-2's column) or with a layout given keeps it.
  if new.is_poem then
    new.layout := 'poem';
  elsif new.layout = 'prose' then
    -- Step 2: otherwise the story decides: its form (S1-E3-01, FORMS-1) and its genres.
    select categories.slug, 'screenplays' = any (stories.genre_slugs)
    into form, is_screenplay
    from public.stories
    join public.categories on categories.id = stories.category_id
    where stories.id = new.story_id;
    -- Step 3: a story that already writes plays goes on writing plays, whatever its genre.
    if is_screenplay and exists (
      select 1 from public.chapters
      where chapters.story_id = new.story_id and chapters.layout = 'play'
        and chapters.deleted_at is null
    ) then
      is_screenplay := false;
    end if;
    new.layout := case
      when form = 'poetry' then 'poem'
      when is_screenplay then 'script'
      when form = 'plays' then 'play'
      else 'prose'
    end;
  end if;
  -- Step 4: the old column follows.
  new.is_poem := new.layout = 'poem';
  return new;
end;
$$;
comment on function public.chapters_start_layout() is
  'Trigger: a new chapter''s layout comes from the story: Poetry a poem, the Screenplays genre a script, Plays a play (LAYOUTS-1, S1-E3-25).';

-- Step 3: the writer may switch to and from a script.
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
