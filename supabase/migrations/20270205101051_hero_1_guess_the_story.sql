-- HERO-1: "Which story is this?" in the landing's passage panel (board A02, approved by Robert
-- 4 Dec 2026, 19:39 UTC; Robert's canvas comment 4 Dec 2026, 12:53 UTC: the passage becomes a
-- guess, A, B or C, with no score).
--
-- Why now: NEWLOOK-3b left the guess for "its own pull request after the page bundles" and that
--   pull request was never made, so the new look went live with the story's name printed under the
--   passage instead (Robert spotted it, 12 Dec 2026, 04:51 UTC).
-- What it does: landing_passage() also returns `choices`, three titles with their authors in random
--   order: the passage's own story and two other classics from the same pool (the same language
--   first), so the page can ask "Which story is this?". Everything else it returns is unchanged.
-- What it doesn't do: keep any answer. The guess lives only in the visitor's browser: no score, no
--   table, nothing logged.
-- Who reads it: src/features/website/api/landingPassage.ts (the landing's passage panel).
-- Personal data: none.

/**
 * landing_passage: one short passage for the landing's passage panel (board A02), for anyone,
 * visitors included. It comes from the first chapter of a classic in the wanted language (English
 * when that language has none), rated for all ages, readable in every country, not hidden or
 * removed by staff. A different classic from the one named in skip_slug, so "Another passage"
 * moves on (that classic may still be one of the wrong choices). With it come three choices for "Which story is this?" (HERO-1).
 * Inputs: wanted_language, the interface language ('ro', 'en', …); skip_slug, the story shown
 *   now, or null.
 * Returns: { passage, story_slug, story_title, author, chapter_code, chapter_title, choices }, where
 *   choices is an array of { title, author } in random order holding the passage's story and up to
 *   two others (fewer when the pool is that small: the page then shows the source instead); or null
 *   when no classic fits (the panel then stays away).
 * Errors: none. Where it fits: src/features/website/api/landingPassage.ts.
 */
create or replace function public.landing_passage(wanted_language text default 'en', skip_slug text default null)
returns jsonb
language sql
volatile
security definer
set search_path = ''
as $$
  with candidates as (
    -- Step 1: up to 30 classics in random order, the wanted language first, then English. The CTE
    -- is read twice below, so Postgres works it out once and both reads see the same 30.
    select stories.id, stories.slug, stories.title, authors.name as author,
      (stories.language_code = wanted_language) as is_wanted
    from public.stories
    join public.classic_authors as authors on authors.id = stories.classic_author_id
    where stories.deleted_at is null and stories.visibility = 'public'
      and stories.first_published_at is not null and stories.rating = 'all_ages'
      and stories.title_hidden_at is null and not stories.class_only and not stories.is_app_only
      and cardinality(stories.hidden_in_countries) = 0
      and stories.language_code in (wanted_language, 'en')
      and not public.is_moderated_away('story', stories.id)
    order by (stories.language_code = wanted_language) desc, random()
    limit 30
  ),
  answer as (
    -- Step 2: the first classic other than the one shown now (skip_slug) whose first published
    -- chapter has a paragraph that reads alone; one of that chapter's first ten such paragraphs, at
    -- random. The one shown now may still be a wrong choice, so a small pool keeps three titles.
    select candidates.id, candidates.slug, candidates.title, candidates.author, candidates.is_wanted,
      first_chapter.code, coalesce(first_chapter.published_title, '') as chapter_title,
      picked.passage
    from candidates
    cross join lateral (
      select chapters.id, chapters.code, chapters.published_title, chapters.published_body
      from public.chapters
      where chapters.story_id = candidates.id and chapters.status = 'published'
        and chapters.deleted_at is null
        and not public.is_moderated_away('chapter', chapters.id)
      order by chapters.position
      limit 1
    ) as first_chapter
    cross join lateral (
      select paragraphs.passage
      from (select * from public.landing_paragraphs(first_chapter.published_body) limit 10) as paragraphs
      order by random()
      limit 1
    ) as picked
    where candidates.slug is distinct from skip_slug
    order by candidates.is_wanted desc
    limit 1
  ),
  other_titles as (
    -- Step 3: two other classics from the same 30 for the wrong choices, the passage's language
    -- first, each with a title of its own (a classic loaded in two languages can share a title).
    select distinct on (candidates.title) candidates.title, candidates.author, candidates.is_wanted
    from candidates
    cross join answer
    where candidates.id <> answer.id and candidates.title <> answer.title
    order by candidates.title, random()
  ),
  wrong_choices as (
    select other_titles.title, other_titles.author
    from other_titles
    cross join answer
    order by (other_titles.is_wanted = answer.is_wanted) desc, random()
    limit 2
  )
  -- Step 4: the passage and its source as before, plus the three choices in random order.
  select jsonb_build_object(
      'passage', answer.passage,
      'story_slug', answer.slug,
      'story_title', answer.title,
      'author', answer.author,
      'chapter_code', answer.code,
      'chapter_title', answer.chapter_title,
      'choices', (
        select coalesce(jsonb_agg(jsonb_build_object('title', choice.title, 'author', choice.author)
          order by random()), '[]'::jsonb)
        from (
          select answer.title, answer.author
          union all
          select wrong_choices.title, wrong_choices.author from wrong_choices
        ) as choice))
  from answer;
$$;

comment on function public.landing_passage(text, text) is
  'The landing''s passage panel for anyone: a short passage from the first chapter of an all-ages classic every country may read, with its title, author, chapter and three choices for "Which story is this?" (NEWLOOK-3b, HERO-1, board A02).';
revoke execute on function public.landing_passage(text, text) from public;
grant execute on function public.landing_passage(text, text) to anon, authenticated;
