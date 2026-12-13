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
-- - Version 97 (DESIGN, 20:59 UTC): a public space's card no longer draws the space's
--   description; who may post becomes the line above Open space. The description goes into the
--   space page's og:description instead, so space_search_head() now sends it; a public thread's
--   page gets "<title> Join the talk in <space> on <site>." from the thread's title and space.
-- Who calls it: the link-cards Edge Function (link_card_worker_claim() reads the details and the
-- fingerprint, which now carries 'v96'), and server/space-head.ts (space_search_head()).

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

/* ---------- 4. A public space's card and page head (Version 97) ---------- */

/**
 * link_card_space_details: as in NEWLOOK-13b, without the description (Version 97: the card draws
 * the name and who may post; the description goes into og:description). Grants and comment stay.
 */
create or replace function public.link_card_space_details(target_space_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  -- A space has no language of its own; its card is drawn in its owner's interface language.
  select case when public.space_is_searchable(spaces.id) then jsonb_build_object(
      'kind', 'space',
      'language', public.link_card_language(profiles.locale),
      'name', spaces.name,
      'posting', spaces.posting) end
  from public.spaces
  join public.profiles on profiles.id = spaces.user_id
  where spaces.id = target_space_id;
$$;

/**
 * space_search_head: as in NEWLOOK-13b, plus what the page's og:description needs (Version 97,
 * board P04): on a fully public space's own pages its description ('description'); on one of its
 * threads the thread's title and the space's name ('thread', the thread card's details, never a
 * post's words). Both null everywhere else: a private space or class sends neither, as it never
 * sends its name.
 * Inputs: the space's slug and, for a thread's address, the thread's number.
 * Returns: { indexable, card, description, thread }. Grants stay: visitors and members (the page
 * head).
 */
create or replace function public.space_search_head(wanted_slug text, wanted_thread_number bigint default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  space public.spaces;
  is_searchable boolean;
  card jsonb;
  space_description text;
  found_thread_id uuid;
  thread_details jsonb;
begin
  -- Step 1: the live space behind the slug; none has no card and stays out of search.
  select * into space from public.spaces
  where spaces.slug = wanted_slug and spaces.deleted_at is null
  limit 1;
  if not found then
    return jsonb_build_object('indexable', false, 'card', null, 'description', null, 'thread', null);
  end if;
  is_searchable := public.space_is_searchable(space.id);
  -- Step 2: a fully public space: the thread's card and details (title and space name, for the
  -- page's description), else the space's card and description.
  if is_searchable then
    if wanted_thread_number is not null then
      select forum_threads.id into found_thread_id
      from public.forum_threads
      join public.forums on forums.id = forum_threads.forum_id
      where forums.space_id = space.id and forum_threads.thread_number = wanted_thread_number
        and forum_threads.deleted_at is null
      limit 1;
      if found_thread_id is not null then
        card := public.link_card_of('thread', found_thread_id);
        -- Null for a thread moderators hid, which then gets the space's words.
        thread_details := public.link_card_thread_details(found_thread_id);
      end if;
    end if;
    if thread_details is null then
      space_description := nullif(btrim(space.description), '');
    end if;
    card := coalesce(card, public.link_card_of('space', space.id));
  -- Step 3: any other live space: the card that names nothing (P07), and no description.
  elsif not public.is_moderated_away('space', space.id) then
    card := public.link_card_of(
      case when space.kind = 'class' then 'class' else 'private_space' end,
      public.link_card_fixed_subject('ro'));
  end if;
  return jsonb_build_object('indexable', is_searchable, 'card', card, 'description', space_description,
    'thread', thread_details);
end;
$$;

comment on function public.space_search_head(text, bigint) is
  'Whether a space''s pages may be listed by search engines, the link card its links show (the space''s or thread''s, or one that names nothing for a private space or class) and a fully public space''s description or public thread''s title and space name for the page''s og:description, by slug (GROWTH-4, NEWLOOK-13b, LINKCARDS-FIT Version 97).';

/* ---------- 5. Every card drawn again ---------- */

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
