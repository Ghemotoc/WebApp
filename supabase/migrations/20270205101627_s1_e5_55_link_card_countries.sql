-- s1_e5_55_link_card_countries: a link's picture shows what the book's page shows everywhere (S1-E5-55,
-- after S1-E5-51; COUNTRY-1, Robert, 21 November 2026: a story can be closed in chosen countries).
--
-- Why: the picture of a shared link is one file for every country, so it can't ask for the reader's.
-- What changes: one function (link_card_story_details), and the pictures of the classics it touches
-- are due again. The title, author, year and cover stay, as on the book's page (COUNTRY-3).
-- Who calls it: link_card_details(), for the link-cards Edge Function (supabase/functions/link-cards).

/**
 * link_card_story_details: what the link picture of one story may show (NEWLOOK-13b; as of ADULT-18b).
 * New in S1-E5-55: a classic's opening is left out unless the book is open in every country.
 *
 * Inputs: the story's ID. Returns: the details as JSON, or null for a story without a public preview.
 * Errors: none.
 * Who may use it: nobody directly; only the database's own link card functions call it.
 */
create or replace function public.link_card_story_details(story_id uuid)
returns jsonb
language plpgsql stable security definer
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
    -- HISTDOC-1 (board B25): the card says "Historical text" and "Adult", never its genre.
    'historical_document', story.context_note is not null,
    -- Canvas Version 49 (Robert, 11 Dec 2026): a classic's card quotes its opening line, so the
    -- start of its first published chapter goes along; the drawing finds the first sentence.
    -- HISTDOC-1 (board B25): a historical document's card quotes nothing; nor does an Adult classic's,
    -- nor one whose first chapter is 18+ by itself (ADULT-18b).
    -- S1-E5-55: nor a book that isn't open in every country. A picture is the same file for
    -- everybody, so it shows only what the book's page shows everywhere (as get_shared_passage()).
    'opening', case when story.classic_author_id is not null and story.context_note is null
                         and story.rating <> '18_plus'
                         and cardinality(story.hidden_in_countries) = 0 then
      (select case when public.chapter_rating_shown(story, chapters) <> '18_plus'
                   then left(chapters.published_body, 1200) end
       from public.chapters
       where chapters.story_id = story.id and chapters.status = 'published' and chapters.deleted_at is null
         and not public.is_moderated_away('chapter', chapters.id)
       order by chapters.position limit 1) end,
    'cover', jsonb_build_object(
      'kind', story.cover_kind,
      'background', case when story.cover_kind = 'drawn' then story.cover_background
                         else public.automatic_cover_background(story.id) end,
      'style', story.cover_style,
      -- ANTHEM-FLAGS-1 (DESIGN, 16 Dec 2026, 20:37 UTC, board P02 follows the cover): an official
      -- national anthem's card draws its cover in the flag's colour, as the site does; the card's
      -- details change, so its stored picture is redrawn on its own.
      'anthem_flag', (select works.flag_country from public.classic_works as works
                      where works.story_id = story.id and works.anthem_kind = 'national_official'),
      -- HISTDOC-1 (board B25): a historical document always draws the plain cover.
      'plain', story.context_note is not null or story.rating = '18_plus' and (
        story.rating_reasons && array['sexual_content', 'nudity']::public.story_rating_reason[]
        or exists (select 1 from public.genres
                   where genres.slug = any(story.genre_slugs) and genres.minimum_rating = '18_plus'))));
end;
$$;

comment on function public.link_card_story_details(uuid) is
  'Internal: what a story''s link picture may show; a classic''s opening only when the book is open in every country (S1-E5-55).';

-- The pictures of the classics that are closed in some countries are due again. The worker compares
-- each one with its new details, so a picture that never quoted anything isn't drawn a second time.
-- A book that closes or opens later needs nothing here: each change to a story makes its picture due.
update public.link_cards set stale = true
from public.stories
where link_cards.subject_kind = 'story' and link_cards.subject_id = stories.id
  and stories.classic_author_id is not null and cardinality(stories.hidden_in_countries) > 0
  and not link_cards.stale;
