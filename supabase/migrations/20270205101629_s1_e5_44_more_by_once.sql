/*
 * Migration: "More by" shows each book once, and never the book on the page (S1-E5-44, part 2;
 * Oscar, 31 Dec 2026: "As a reader, I want each fact and each book once, so that I trust the page").
 *
 * Why: beside a classic the row left out only the very same row of the stories table. So the book
 * came back as a second copy with the same title, and translations into other languages stood
 * beside the works a reader can read. And when the page was in another language than the book, the
 * two rows under a story could be empty: the check "may this reader see the story?" looked for the
 * edition in the page's language and didn't find the one on screen.
 *
 * What changes:
 *   1. visible_story_by_slug() asks in the story's own language, so the edition on screen counts.
 *   2. more_by_writer() beside a classic holds the same author's works in the book's language, each
 *      title once, without the book itself in any edition or copy. A member's own stories stay as
 *      they were, only without another language of the same story.
 *
 * Every rule about who may see a story is as it was: listed_story_ids() still decides, live.
 * What it adds: no table, column, index, trigger, policy or grant.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: StorySuggestions
 * (the story page, the end of a chapter and the series page) and the story page's first HTML
 * (server/story-links.ts).
 * Guarded by supabase/tests/database/726-more-by-once.test.sql, beside 362-suggestions.
 */

/* ---------- 1. The story on screen, whatever the page's language ---------- */

/**
 * visible_story_by_slug: the story with this address, when the caller may find it in a list.
 *
 * Inputs: the story's address. Returns: its ID and its writer's, or no row. Errors: none.
 * Where it fits: more_by_writer() and stories_like_this(). It calls listed_story_ids(), which holds
 * the rules (rating, blocks, countries, removed stories).
 */
create or replace function public.visible_story_by_slug(story_slug text)
returns table (story_id uuid, writer_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  -- SPEED-1: the one story with this address, then the list's rules for that story alone.
  -- S1-E5-44: asked in the story's own language. A list shows a story once, in the edition that fits
  -- the page, so without this an English book had no rows on a German page.
  select addressed.id, addressed.user_id
  from public.stories as addressed
  cross join lateral public.listed_story_ids('popular', null, null, null, addressed.language_code,
    null, array[addressed.id]) as listed
  where addressed.slug = story_slug;
$$;

comment on function public.visible_story_by_slug(text) is
  'Internal: a story the caller may find in a list, by its slug, in its own language so that the edition on screen counts (S1-E15-06; S1-E5-44).';

/* ---------- 2. "More by": each book once ---------- */

/**
 * more_by_writer: the "More by" row beside a story, most popular first.
 *
 * Beside a classic: the same author's works in the book's language, each title once. The book itself
 * never stands there, as another edition or as a second copy with the same title. A translation that
 * nobody linked to its original can't be recognized, so the row keeps to one language.
 * Beside a member's story: the member's other stories in every language, never a classic.
 *
 * Inputs: the story's address. Returns: {"stories": [cards]}, empty when there is nothing to show;
 * the page then hides the row. Errors: none.
 * Where it fits: open to visitors and members. It calls visible_story_by_slug() and
 * listed_story_ids() for who may see what, and story_card_json() for the cards.
 */
create or replace function public.more_by_writer(story_slug text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  -- Step 1: the story the row sits beside, only when the caller may see it, with its real author
  -- (null for a writer's own story).
  with shown_beside as (
    select visible.writer_id, stories.classic_author_id,
      -- One ID for the story and its other languages.
      coalesce(stories.edition_of_story_id, stories.id) as first_edition_id,
      public.normalise_tag(stories.title) as title_key,
      -- Beside a classic, the works in its language; "no" and "nn" are Norwegian like "nb".
      case when stories.classic_author_id is null then null
           when stories.language_code in ('nb', 'nn', 'no') then 'nb,nn,no'
           else stories.language_code end as wanted_languages
    from public.visible_story_by_slug(story_slug) as visible
    join public.stories on stories.id = visible.story_id
  ),
  -- Step 2: the other stories with the same byline (SPEED-1: found through the author's or the
  -- writer's index, so the rest of the library stays unread).
  same_byline as (
    -- A classic: the same real author, whichever account published it, but not the same book.
    select other_story.id
    from shown_beside
    join public.stories as other_story on other_story.classic_author_id = shown_beside.classic_author_id
    where coalesce(other_story.edition_of_story_id, other_story.id) <> shown_beside.first_edition_id
      and public.normalise_tag(other_story.title) <> shown_beside.title_key
    union all
    -- A writer's own story: the same writer's own stories, never a classic.
    select other_story.id
    from shown_beside
    join public.stories as other_story on other_story.user_id = shown_beside.writer_id
    where shown_beside.classic_author_id is null and other_story.classic_author_id is null
      and coalesce(other_story.edition_of_story_id, other_story.id) <> shown_beside.first_edition_id
  ),
  -- Step 3: those the caller may see. For a classic, copies with the same title are counted from
  -- the most popular down; a member may give two stories the same title, so theirs all count as 1.
  visible_others as (
    select stories.id, coalesce(scores.score, 0) as score, stories.first_published_at,
      case when stories.classic_author_id is null then 1
           else row_number() over (
             partition by stories.classic_author_id, public.normalise_tag(stories.title)
             order by coalesce(scores.score, 0) desc, stories.first_published_at desc nulls last,
                      stories.id) end as copy_number
    from public.listed_story_ids('popular', null, null, null,
           (select shown_beside.wanted_languages from shown_beside), null,
           array(select same_byline.id from same_byline)) as listed
    join public.stories on stories.id = listed.story_id
    left join public.story_scores as scores on scores.story_id = stories.id
  ),
  -- Step 4: the first copy of each, most popular first.
  others as (
    select visible_others.id, visible_others.score, visible_others.first_published_at
    from visible_others
    where visible_others.copy_number = 1
    order by visible_others.score desc, visible_others.first_published_at desc nulls last
    limit public.suggestion_row_size()
  )
  -- Step 5: the cards, in the same order.
  select jsonb_build_object('stories', coalesce(
    (select jsonb_agg(public.story_card_json(others.id) order by others.score desc,
                      others.first_published_at desc nulls last) from others), '[]'::jsonb));
$$;

comment on function public.more_by_writer(text) is
  'More by: the other stories with the same byline the caller may see, most popular first (S1-E15-06). Beside a classic: the author''s works in the book''s language, each title once, never the book itself in another edition or copy (S1-E5-44). Beside a member''s story: the member''s other stories. For visitors and members.';
