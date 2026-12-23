/*
 * Migration: a poem looks like a poem wherever a passage of it is shown (story S1-E5-20; Robert,
 * 23 Dec 2026, 13:07 UTC: "whenever you're getting out poems, make sure they look like that").
 *
 * Why: the functions that take a passage out of a chapter turned every line break into a space, so
 * a stanza on the home page read as one run of prose, sometimes with the stanza's number ("I") in
 * front of its first word.
 *
 * What changes:
 *   1. passage_with_lines() is new and internal: the one place that decides which line breaks stay.
 *   2. landing_paragraphs() and landing_passage() (home page, Classics, landing pages) keep a
 *      stanza's lines and leave out a first line that is only the stanza's number.
 *   3. paragraph_excerpt() and writer_loved_lines() ("Lines readers loved") keep the lines, and cut
 *      a long stanza at the end of a line.
 *   4. quoted_passage_with_lines() is new and internal: it finds a quoted passage in its chapter
 *      again. The last step uses it once, on forum posts that quoted a poem before this change.
 * Prose reads exactly as before. No table, policy or grant for members changes.
 *
 * Which line breaks stay: the chapter decides, never the length of a line. In a poem or a play
 * (chapters.layout) every line break stays. In any other chapter a line break stays only where the
 * writer set one, which Markdown stores as two spaces or a backslash at the end of the line: the
 * public-domain poems are stored this way, and so are songs and letters inside a novel.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the results:
 * src/features/website/api/landingPassage.ts and src/features/writing/api/insights.ts, drawn by
 * src/components/ui/PassageLines.tsx. Guarded by
 * supabase/tests/database/644-poems-keep-their-lines.test.sql.
 */

/* ---------- 1. Which line breaks stay ---------- */

/**
 * passage_with_lines: a passage with single spaces, its line breaks kept where they belong
 *   (S1-E5-20). A line's indent is stored as non-breaking spaces, which stay too.
 *
 * Inputs: the words; keeps_every_line, true for a chapter laid out as a poem or a play.
 * Returns: the words, one line of a poem on each line, an empty line between two stanzas.
 * Errors: none. Internal: landing_paragraphs(), paragraph_excerpt(), quoted_passage_with_lines().
 */
create function public.passage_with_lines(words text, keeps_every_line boolean)
returns text
language sql
immutable
set search_path = ''
as $$
  with marked as (
    -- Step 1: a line break the writer set (two spaces or a backslash before it) gets a mark that no
    -- text holds; in a poem or a play every line break gets it.
    select regexp_replace(coalesce(words, ''),
      case when keeps_every_line then '( {2,}|\\)?\n' else '( {2,}|\\)\n' end, chr(1), 'g') as text
  ),
  tidied as (
    -- Step 2: every other run of spaces and line breaks is one space, as in prose. Non-breaking
    -- spaces are left out of the run (\s would take them too), because they hold a line's indent.
    -- Step 3: the marks become line breaks again; two empty lines in a row count as one.
    select btrim(regexp_replace(
        regexp_replace(regexp_replace(marked.text, '[ \t\r\n\f\v]+', ' ', 'g'), ' *' || chr(1) || ' *', E'\n', 'g'),
        '\n{3,}', E'\n\n', 'g'), E' \n') as text
    from marked
  )
  -- Step 4: prose has no indent, so it starts at its first word.
  select case when strpos(tidied.text, E'\n') > 0 then tidied.text else btrim(tidied.text, E' \u00a0') end
  from tidied;
$$;
comment on function public.passage_with_lines(text, boolean) is
  'Internal: a passage with single spaces and the line breaks its writer set (S1-E5-20).';
revoke execute on function public.passage_with_lines(text, boolean) from public, anon, authenticated;

/* ---------- 2. The passage on the home page, Classics and landing pages ---------- */

drop function public.landing_paragraphs(text);

/**
 * landing_paragraphs: the paragraphs and stanzas of a chapter that read well alone (NEWLOOK-3b;
 *   S1-E5-20 keeps a stanza's lines).
 *
 * Inputs: the chapter's text; keeps_every_line, true for a chapter laid out as a poem or a play.
 * Returns: each one's place in the chapter and its words, a stanza with its line breaks.
 * Errors: none. Internal: landing_passage().
 */
create function public.landing_paragraphs(chapter_body text, keeps_every_line boolean)
returns table (place bigint, passage text)
language sql
immutable
set search_path = ''
as $$
  -- Step 3: a stanza may start with a line that holds only its number ("I", "XIV.", "3"). The
  -- number isn't part of the poem, so the passage starts at the first line of words.
  select pieces.place,
    regexp_replace(
      public.passage_with_lines(regexp_replace(pieces.piece, '[*_]+', '', 'g'), keeps_every_line),
      '^\(?([IVXLCDM]+|[0-9]+)[.):]*\n+', '')
  from regexp_split_to_table(coalesce(chapter_body, ''), '\n\s*\n') with ordinality as pieces (piece, place)
  -- Step 1: words only: no Markdown block that starts with a sign, and no link or picture.
  where btrim(pieces.piece) !~ '^[#>|!\[\-*+0-9]'
    and pieces.piece !~ '\]\('
    -- Step 2: long enough to say something, short enough to read in a breath.
    and array_length(regexp_split_to_array(btrim(pieces.piece), '\s+'), 1) between 12 and 60;
$$;
comment on function public.landing_paragraphs(text, boolean) is
  'Internal: the paragraphs and stanzas of a chapter that read well alone, 12 to 60 words, a stanza with its lines (NEWLOOK-3b, S1-E5-20).';
revoke execute on function public.landing_paragraphs(text, boolean) from public, anon, authenticated;

/** landing_passage: a passage of a classic for the front page (NEWLOOK-3b, HERO-1, ADULT-18b). New in
 *  S1-E5-20: a stanza comes with its lines, so `passage` may hold line breaks. Nothing else changes. */
create or replace function public.landing_passage(wanted_language text default 'en', skip_slug text default null)
returns jsonb
language sql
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
      select chapters.id, chapters.code, chapters.published_title, chapters.published_body,
        chapters.own_rating,
        chapters.layout in ('poem', 'play') as keeps_every_line
      from public.chapters
      where chapters.story_id = candidates.id and chapters.status = 'published'
        and chapters.deleted_at is null
        and not public.is_moderated_away('chapter', chapters.id)
      order by chapters.position
      limit 1
    ) as first_chapter
    cross join lateral (
      select paragraphs.passage
      from (select * from public.landing_paragraphs(first_chapter.published_body,
                                                    first_chapter.keeps_every_line) limit 10) as paragraphs
      order by random()
      limit 1
    ) as picked
    where candidates.slug is distinct from skip_slug
      and coalesce(first_chapter.own_rating, 'all_ages') = 'all_ages'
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

/* ---------- 3. "Lines readers loved" ---------- */

drop function public.paragraph_excerpt(text);

/**
 * paragraph_excerpt: the first words of a paragraph as the dashboard shows them (IDEAS-1d): a
 *   picture as its alt text in brackets, other Markdown marks dropped, at most 160 characters. New
 *   in S1-E5-20: a stanza keeps its lines, and one that is too long ends at the end of a line.
 *
 * Inputs: the block's text; keeps_every_line, true for a chapter laid out as a poem or a play.
 * Returns: the excerpt. Errors: none. Internal: writer_loved_lines().
 */
create function public.paragraph_excerpt(block_text text, keeps_every_line boolean)
returns text
language sql
immutable
set search_path = ''
as $$
  with plain as (
    -- Step 1: the words without their Markdown marks, with the lines the writer set.
    select public.passage_with_lines(regexp_replace(
      regexp_replace(coalesce(block_text, ''), '!\[([^\]]*)\]\([^)]*\)', '[\1]', 'g'),
      '[*_>#`]+', '', 'g'), keeps_every_line) as words
  )
  -- Step 2: at most 160 characters. The 161st character is read too: when it is a line break, the
  -- line before it is whole and stays.
  select case
    when char_length(plain.words) <= 160 then plain.words
    when strpos(left(plain.words, 161), E'\n') > 0 then
      btrim(regexp_replace(left(plain.words, 161), '\n[^\n]*$', ''), E' \n')
    else left(plain.words, 160)
  end
  from plain;
$$;
comment on function public.paragraph_excerpt(text, boolean) is
  'Internal: a paragraph''s first words for the dashboard, a stanza with its lines (IDEAS-1d, S1-E5-20).';
revoke execute on function public.paragraph_excerpt(text, boolean) from public, anon, authenticated;

/** writer_loved_lines: a chapter's five paragraphs that readers shared and commented on most
 *  (IDEAS-1d). New in S1-E5-20: the excerpt of a stanza keeps its lines. Nothing else changes. */
create or replace function public.writer_loved_lines(target_chapter_id uuid, writer_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with paragraphs as (
    select blocks.block_number, blocks.block_text, public.paragraph_key_of(blocks.block_text) as paragraph_key,
      chapters.layout in ('poem', 'play') as keeps_every_line
    from public.chapters, lateral public.chapter_blocks(chapters.published_body) as blocks
    where chapters.id = target_chapter_id
  ),
  counted as (
    select paragraphs.block_number, paragraphs.block_text, paragraphs.keeps_every_line,
      (select coalesce(sum(paragraph_shares.total), 0) from public.paragraph_shares
        where paragraph_shares.chapter_id = target_chapter_id
          and paragraph_shares.paragraph_key = paragraphs.paragraph_key) as shares,
      (select count(*) from public.comments
        where comments.chapter_id = target_chapter_id
          and comments.paragraph_key = paragraphs.paragraph_key
          and comments.user_id <> writer_id
          and public.comment_is_shown_to_caller(comments)) as comments
    from paragraphs
  ),
  top_five as (
    select * from counted where shares + comments > 0
    order by shares + comments desc, block_number
    limit 5
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'number', top_five.block_number,
    'excerpt', public.paragraph_excerpt(top_five.block_text, top_five.keeps_every_line),
    'shares', public.shown_count(top_five.shares),
    'comments', public.shown_count(top_five.comments),
    'total', public.shown_count(top_five.shares + top_five.comments)
  ) order by top_five.shares + top_five.comments desc, top_five.block_number), '[]'::jsonb)
  from top_five;
$$;

/* ---------- 4. Forum quotes made before this change ---------- */

/**
 * quoted_passage_with_lines: finds a quoted passage in its chapter again and gives it back with the
 *   poem's lines (S1-E5-20). "Discuss in the forums" used to put a stanza on one line.
 *
 * Inputs: the quote, on one line; the chapter's text; the first and last block it was taken from;
 *   keeps_every_line, true for a chapter laid out as a poem or a play.
 * Returns: the same words with their line breaks; null when the words aren't there any more (the
 *   writer changed them) or when they are prose, so the caller leaves the quote alone.
 * Errors: none. Internal: the step below, once.
 */
create function public.quoted_passage_with_lines(quoted text, chapter_body text, first_block integer,
  last_block integer, keeps_every_line boolean)
returns text
language sql
immutable
set search_path = ''
as $$
  with source as (
    -- Step 1: the blocks as a reader sees them: Markdown marks out, lines kept, an empty line
    -- between two blocks.
    select string_agg(public.passage_with_lines(regexp_replace(blocks.block_text, '[*_>#`]+', '', 'g'),
      keeps_every_line), E'\n\n' order by blocks.block_number) as words
    from public.chapter_blocks(chapter_body) as blocks
    where blocks.block_number between first_block and last_block
  ),
  found as (
    -- Step 2: the quoted words in the same order, with any space or line break between them. Every
    -- sign in the quote is escaped, so it can only match itself.
    select substring(source.words from
      '(' || regexp_replace(regexp_replace(btrim(quoted), '([^[:alnum:][:space:]])', '\\\1', 'g'),
                            '\s+', '[\\s\u00a0]+', 'g') || ')') as words
    from source
  )
  -- Step 3: a line break inside a stanza makes it verse; an empty line alone is only a new paragraph.
  select found.words from found where found.words ~ '[^\n]\n[^\n]';
$$;
comment on function public.quoted_passage_with_lines(text, text, integer, integer, boolean) is
  'Internal: a quoted passage found in its chapter again, with the poem''s line breaks (S1-E5-20).';
revoke execute on function public.quoted_passage_with_lines(text, text, integer, integer, boolean)
  from public, anon, authenticated;

-- Forum posts started from a passage: "> the words", an empty line, then the link to the passage
-- (src/features/sharing/lib/passageThread.ts). Only the line breaks inside that quote change; the
-- words, the member's own text and the "edited" note stay as they are.
do $$
declare
  post record;
  with_lines text;
begin
  for post in
    select forum_posts.id, forum_posts.body, parts.found[1] as quoted, chapters.published_body,
      parts.found[4]::integer as first_block, coalesce(parts.found[5], parts.found[4])::integer as last_block,
      chapters.layout in ('poem', 'play') as keeps_every_line
    from public.forum_posts
    cross join lateral (select regexp_match(forum_posts.body,
      '^> ([^\n]+)\n\n\[[^\]]*\]\([^)\s]*/s/([^/)\s]+)/([^/)\s]+)/p([0-9]{1,6})(?:-([0-9]{1,6}))?\)') as found) as parts
    join public.stories on stories.slug = parts.found[2]
    join public.chapters on chapters.story_id = stories.id and chapters.code = parts.found[3]
    where forum_posts.deleted_at is null
  loop
    -- Step 1: the quote with its lines, or nothing to do.
    with_lines := public.quoted_passage_with_lines(post.quoted, post.published_body, post.first_block,
      post.last_block, post.keeps_every_line);
    continue when with_lines is null;
    -- Step 2: the same quote in Markdown: two spaces end a line, and an empty line stays in the quote.
    with_lines := replace(with_lines, E'\n\n', chr(1));
    with_lines := replace(replace(with_lines, E'\n', E'  \n> '), chr(1), E'\n>\n> ');
    begin
      update public.forum_posts
      set body = '> ' || with_lines || substr(post.body, char_length('> ' || post.quoted) + 1)
      where forum_posts.id = post.id;
    exception when insufficient_privilege or check_violation then
      -- A locked class refuses changes, and a forum's word limit may; that quote stays as it was.
      raise notice 'A quoted passage kept its old form (S1-E5-20).';
    end;
  end loop;
end;
$$;
