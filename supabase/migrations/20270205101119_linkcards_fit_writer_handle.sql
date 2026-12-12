-- LINKCARDS-FIT: the link preview cards' fit system and "by @username" (canvas Versions 94 to
-- 96, Robert, 12 Dec 2026), and every card drawn again.
--
-- Why:
-- - Version 94 and 95 (Robert, 18:42 and 20:09 UTC): a card names a member by pen name, else by
--   "@username" (never the bare handle), and "by …" always sits on its own line. The cards' words
--   come from these details, so the writer's name the database sends now carries the "@" when
--   there is no pen name. A classic keeps its author's name.
-- - Version 96 (Robert, 20:14 UTC, "a design thinking system"): the link-cards Edge Function fits
--   long titles, usernames and pen names by rule (P07 "How the words fit"). Every existing card
--   looks different, so the drawing's version moves to 'v96' and every card is marked due.
-- Who calls it: the link-cards Edge Function (link_card_worker_claim() reads the details and the
-- fingerprint, which now carries 'v96').

/* ---------- 1. A member's name on a card ---------- */

/**
 * link_card_writer_name: how a link card names a member (canvas Version 94): the pen name when
 * there is one, else "@" and the username.
 * Inputs: the username and the pen name (either may be null). Returns: the name. Internal: only
 * the card details functions call it.
 */
create or replace function public.link_card_writer_name(handle text, pen_name text)
returns text
language sql
immutable
set search_path = ''
as $$
  select coalesce(nullif(btrim(pen_name), ''), '@' || handle);
$$;

comment on function public.link_card_writer_name(text, text) is
  'How a link card names a member: the pen name, else @username (LINKCARDS-FIT, canvas Version 94).';
revoke all on function public.link_card_writer_name(text, text) from public, anon, authenticated;

/* ---------- 2. The story card's writer ---------- */

/**
 * link_card_story_details: unchanged from LINKCARDS-V88 except the writer, which is the classic's
 * author, else link_card_writer_name(). Grants and comment stay as they were.
 */
create or replace function public.link_card_story_details(story_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story public.stories;
  card_language text;
begin
  -- Step 1: a live story with a public preview, as get_link_preview() decides.
  select * into story from public.stories
  where stories.id = story_id and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  story := public.story_as_shown(story);
  card_language := public.link_card_language(story.language_code);
  -- Step 2: the details. Every story's cover is drawn in its colour, except an Adult story with
  -- sexual content or nudity, or an Erotica (18+) genre: that one gets the plain cover ('plain';
  -- Robert, 11 Dec 2026, replacing P07's plain cover for every Young Adult and Adult story). An
  -- automatic or uploaded cover sends the automatic design's colour, the one the site draws for
  -- it (automatic_cover_background()).
  return jsonb_build_object(
    'kind', case when story.classic_author_id is null then 'story' else 'classic' end,
    'language', card_language,
    'title', story.title,
    -- LINKCARDS-FIT (canvas Version 94): a classic names its author; anyone else is named by
    -- pen name, else "@username", as every card writes a member's name.
    'writer', (select coalesce(
                 (select classic_authors.name from public.classic_authors
                  where classic_authors.id = story.classic_author_id),
                 public.link_card_writer_name(profiles.handle, profiles.pen_name))
               from public.profiles where profiles.id = story.user_id),
    'blurb', nullif(btrim(story.blurb), ''),
    'rating', story.rating,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, card_language),
    'completion', story.completion_status,
    'chapter_count', (select count(*) from public.chapters
                      where chapters.story_id = story.id and chapters.status = 'published'
                        and chapters.deleted_at is null),
    'year', case when story.classic_author_id is not null then story.first_published_year end,
    -- Canvas Version 49 (Robert, 11 Dec 2026): a classic's card quotes its opening line, so the
    -- start of its first published chapter goes along; the drawing finds the first sentence.
    'opening', case when story.classic_author_id is not null then
      (select left(chapters.published_body, 1200) from public.chapters
       where chapters.story_id = story.id and chapters.status = 'published' and chapters.deleted_at is null
         and not public.is_moderated_away('chapter', chapters.id)
       order by chapters.position limit 1) end,
    'cover', jsonb_build_object(
      'kind', story.cover_kind,
      'background', case when story.cover_kind = 'drawn' then story.cover_background
                         else public.automatic_cover_background(story.id) end,
      'style', story.cover_style,
      'plain', story.rating = '18_plus' and (
        story.rating_reasons && array['sexual_content', 'nudity']::public.story_rating_reason[]
        or exists (select 1 from public.genres
                   where genres.slug = any(story.genre_slugs) and genres.minimum_rating = '18_plus'))));
end;
$$;

/* ---------- 3. The writer card's name ---------- */

/**
 * link_card_writer_details: unchanged except the name, now link_card_writer_name().
 */
create or replace function public.link_card_writer_details(person_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  person public.profiles;
  shown_stories uuid[];
begin
  -- Step 1: only an adult whose profile is open to everyone.
  if not public.profile_is_searchable(person_id) then
    return null;
  end if;
  select * into person from public.profiles where profiles.id = person_id;
  -- Step 2: the stories a visitor sees on the profile: public, published, not a class's or a
  -- classic's, not moderated away.
  select coalesce(array_agg(stories.id), '{}') into shown_stories
  from public.stories
  where stories.user_id = person_id and stories.deleted_at is null
    and stories.first_published_at is not null and stories.visibility = 'public'
    and not stories.class_only and stories.classic_author_id is null
    and not public.is_moderated_away('story', stories.id);
  -- Step 3: the details.
  return jsonb_build_object(
    'kind', 'writer',
    'language', public.link_card_language(person.locale),
    -- LINKCARDS-FIT (canvas Version 94): pen name, else "@username".
    'name', public.link_card_writer_name(person.handle, person.pen_name),
    'line', nullif(btrim(person.headline), ''),
    'story_count', cardinality(shown_stories),
    'chapter_count', (select count(*) from public.chapters
                      where chapters.story_id = any (shown_stories) and chapters.status = 'published'
                        and chapters.deleted_at is null));
end;
$$;

/* ---------- 4. Every card drawn again ---------- */

/**
 * link_card_drawing_version: 'v96', canvas Version 96's fit system (see LINKCARDS-V88 for why a
 * new drawing needs a new version).
 */
create or replace function public.link_card_drawing_version()
returns text
language sql
immutable
set search_path = ''
as $$
  select 'v96'::text;
$$;

-- The version changed every card's fingerprint; mark them due, let go of claims and start the
-- failure counts again. The claim takes the site, join and invitation cards first.
update public.link_cards set stale = true, claimed_at = null, draw_failures = 0;
