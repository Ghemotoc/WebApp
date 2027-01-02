-- S1-E3-27 and S1-E3-26: two new genres, Song lyrics and Audio drama (Robert, 31 December 2026:
-- "build it"; boards D34 and D35).
--
-- Why:
-- - A writer of songs or of audio drama had no genre to choose, so readers couldn't find the work.
-- - The genre also tells the editor what to show: the Verse, Chorus and Bridge buttons in a song,
--   the Sound and Music buttons in an audio drama (src/features/writing/, songParts.ts and
--   playSounds.ts).
-- - Both stand at the end of their group, and both are open to every reader, like the genres
--   beside them. The list grows from 173 to 175.
-- Who reads it: the genre picker, the lists and searches by genre and set_my_story_genres(), which
-- checks a story's genres against this table. The table's policy and grants (S1-E3-01) already
-- cover new rows. The chapters themselves don't change.

-- Step 1: the two genres, with their names in the ten languages.
insert into public.genres (position, group_key, slug, name_en, name_ro, minimum_rating, names) values
  (420, 'poetry', 'song_lyrics', 'Song lyrics', 'Versuri de cântece', 'all_ages',
    '{"sv": "Låttexter", "nb": "Sangtekster", "da": "Sangtekster", "de": "Songtexte", "fr": "Paroles de chansons", "es": "Letras de canciones", "it": "Testi di canzoni", "pt": "Letras de música"}'),
  (503, 'drama', 'audio_drama', 'Audio drama', 'Teatru radiofonic', 'all_ages',
    '{"sv": "Radioteater", "nb": "Hørespill", "da": "Hørespil", "de": "Hörspiele", "fr": "Fictions audio", "es": "Radioteatro", "it": "Radiodrammi", "pt": "Radioteatro"}')
on conflict (slug) do nothing;

-- Step 2: a new chapter of a Song lyrics story starts as a poem and one of an Audio drama as a
-- play, also when the story's form is another one. A chapter that exists keeps its layout.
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
