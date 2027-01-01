-- s1_e5_43_44_writer_works_once: a writer's page starts with a work in its own language, and "More by"
-- shows each book once. Two stories in one migration (Oscar, BUILD ORDER, 1 January 2027).
--
-- S1-E5-43, classic_author_page(): the work to start with was the most read one in any language, so an
--   English page could offer a Portuguese title. Only the order of step 3 changes; the works, the
--   count and who may open them stay. Who calls it: src/features/authors/api/authorPage.ts and
--   server/author-head.ts.
-- S1-E5-44, part 2, visible_story_by_slug() and more_by_writer(): beside a classic the row left out
--   only the very same story, so the book came back as a second copy or a translation. And when the
--   page was in another language than the book, the two rows under a story could be empty. Now the
--   row holds the author's works in the book's language, each title once. A member's own stories
--   stay as they were, only without another language of the same story. Who calls them:
--   StorySuggestions and server/story-links.ts.
-- Every rule about who may see a story stays: listed_story_ids() and listed_stories() decide, live.
-- What it adds: no table, column, index, trigger, policy, grant or personal data.
-- Guarded by 725-writer-page-starts-in-its-language, 726-more-by-once and 362-suggestions.

/* ---------- 1. The writer's page (S1-E5-43) ---------- */

/**
 * classic_author_page: a classic writer's page, as this reader sees it.
 *
 * Input: author_slug, the writer's address name. The page's language comes from the request
 *   (page_language()) and the reader's country and age from the session.
 * Returns: the page; {moved_to} for an address that changed; null with fewer than three works, for a
 *   collection and for an unknown address.
 * Errors: none. Who may use it: everyone, because the page is public.
 */
create or replace function public.classic_author_page(author_slug text) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  author public.classic_authors;
  moved_to text;
  shown_ids uuid[];
  works_total integer;
  best_id uuid;
  page_language_code text := public.page_language();
begin
  -- Step 1: the author by address, or the address it moved to.
  select * into author from public.classic_authors where classic_authors.slug = lower(btrim(author_slug));
  if not found then
    select classic_authors.slug into moved_to
    from public.classic_author_old_slugs as old_slugs
    join public.classic_authors on classic_authors.id = old_slugs.author_id
    where old_slugs.slug = lower(btrim(author_slug));
    return case when moved_to is not null then jsonb_build_object('moved_to', moved_to) end;
  end if;
  -- S1-E5-17: a collection ("Traditional") is not a writer, so it has no page.
  if author.is_collection then
    return null;
  end if;
  -- Step 2: the works this reader may open, one edition each (listed_stories() applies every rule).
  shown_ids := array(select listed.id
                     from public.listed_stories('classic_author', author.id::text, null, null, null) as listed);
  -- S1-E5-17 (Robert, 26 Dec 2026): a page only from three works, counted for this reader.
  works_total := public.classic_works_count(shown_ids);
  -- S1-E5-33: works spread over languages are counted by a person. That number is right only for a
  -- reader who may open every book, and never with fewer than three books here.
  if author.works_by_hand > works_total and cardinality(shown_ids) >= public.classic_author_page_minimum()
     and public.classic_author_shows_every_book(author.id) then
    works_total := author.works_by_hand;
  end if;
  if works_total < public.classic_author_page_minimum() then
    return null;
  end if;
  -- Step 3: "Start with": a work in the page's language first, so the reader can read it (S1-E5-43).
  -- Among those, or when there is none: staff's pick when this reader may open it, else the most read.
  select shown.id into best_id
  from public.stories as shown
  where shown.id = any (shown_ids)
  order by (shown.language_code = page_language_code
            -- The site's Norwegian is Bokmål; a book may only say "Norwegian" or Nynorsk.
            or (page_language_code = 'nb' and shown.language_code in ('no', 'nn'))) is true desc,
           (author.best_story_id in (shown.id, shown.edition_of_story_id)) is true desc,
           public.story_read_total(shown.id) desc, shown.title
  limit 1;
  -- Step 4: the page.
  return jsonb_build_object(
    -- The key of the list of works, browse_stories('classic_author', id). An author isn't a member,
    -- so this is no user ID.
    'id', author.id,
    'slug', author.slug,
    'name', author.name,
    'birth_year', author.birth_year,
    'died_year', author.died_year,
    'pronoun', author.pronoun,
    'texts', public.classic_author_texts(
      author.lede_views, author.hook_views, author.bio_views, author.fun_fact_views),
    'source_links', author.source_links,
    'wikidata_id', author.wikidata_id,
    'portrait', case
      when public.author_portrait_is_shown(author.portrait_path)
      then jsonb_build_object('path', author.portrait_path, 'credit', author.portrait_credit,
             'licence', author.portrait_licence, 'source_url', author.portrait_source_url) end,
    'works_count', works_total,
    -- The kinds of the other works: the page's grid leaves out the one under "Start here".
    'kinds', (
      select coalesce(jsonb_agg(jsonb_build_object('kind', groups.kind_group, 'count', groups.total)
                                order by array_position(
                                  array['novel', 'short_story', 'fairy_tale', 'poem', 'play', 'essay', 'anthem'],
                                  groups.kind_group)), '[]'::jsonb)
      from (select public.classic_work_kind_group(coalesce(shown.edition_of_story_id, shown.id)) as kind_group,
                   count(*) as total
            from public.stories as shown where shown.id = any (shown_ids) and shown.id <> best_id
            group by 1) as groups
      where groups.kind_group is not null),
    'languages', (
      select coalesce(jsonb_agg(jsonb_build_object('code', languages.code, 'count', languages.total)
                                order by languages.total desc, languages.code), '[]'::jsonb)
      from (select works.original_language as code, count(*) as total
            from public.stories as shown
            join public.classic_works as works on works.story_id = coalesce(shown.edition_of_story_id, shown.id)
            where shown.id = any (shown_ids)
            group by works.original_language) as languages),
    'in_english', (
      select count(*) from public.stories as shown
      where shown.id = any (shown_ids)
        and exists (select 1 from public.stories as editions
                    where coalesce(editions.edition_of_story_id, editions.id)
                          = coalesce(shown.edition_of_story_id, shown.id)
                      and editions.language_code = 'en' and editions.deleted_at is null
                      and editions.first_published_at is not null)),
    'best', public.story_card_json(best_id),
    'updated_at', author.updated_at);
end;
$$;

comment on function public.classic_author_page(text) is
  'A classic writer''s page as this reader sees it, starting with a work in the page''s language; null under three works or for a collection, {moved_to} for an old address. Public (AUTHOR-1a, S1-E5-17, S1-E5-43).';

/* ---------- 2. The story on screen, whatever the page's language ---------- */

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

/* ---------- 3. "More by": each book once ---------- */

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
