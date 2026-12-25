-- Migration: better passages for "Guess the title" (story S1-E11-113).
--
-- What it does:
--   1. Adds three tags for classics: Hymn, Anthem and Carol, with their names in ten languages.
--   2. Adds two settings, the genres and the tags the game leaves out. The owner and admins change
--      them on Staff › Settings › Content, without a release.
--   3. Adds passage_reads_alone(): is a paragraph made of whole sentences, and does it keep the title
--      and the author's name to itself?
--   4. Changes landing_passage(): the paragraph comes from any chapter of a work, not only the
--      opening. Works on the two lists, anthems and works nobody has given a genre yet stay out, and
--      works rated 13+ come in beside those for all ages.
--   5. Adds first_chapter_passage() for "Read a first chapter now" on landing pages, which still needs
--      the opening. Both ask pick_classic_passage(), so both leave out the same works.
--
-- Who decided: Robert, 25 Dec 2026, 10:56 UTC ("I would rather not have necessarily religious titles,
-- or anthems or hymns", "just one paragraph at random from any of the works") and 10:59 UTC (tags for
-- hymns, anthems and carols; works tagged Faith out too; the paragraph never holds the title or the
-- author's name). The works stay on the site: only this game leaves them out.
-- Where it fits: useLandingPassage() asks for the passage for the home page (LandingPassagePanel), the
-- Classics page (ClassicsPassageCard) and landing pages (FirstChapterBlock); the apps' Home asks too.
-- No table, column or policy changes. Rollback: put landing_passage() of
-- 20270205101353 back.

/* ---------- 1. The three tags ---------- */

-- Approved from the start and found by their English name. The classics loader may make them first,
-- with fewer names: then the row stays, only a waiting one becomes approved, and the names that are
-- missing are added below.
insert into public.tags (name, normalised_name, status)
select given.name, public.normalise_tag(given.name), 'approved'
from unnest(array['Hymn', 'Anthem', 'Carol']) as given (name)
on conflict (normalised_name) do update set status = 'approved' where tags.status = 'waiting';

-- Robin (languages) chose the names, 25 Dec 2026. "Anthem" also holds songs of regions and towns, so
-- its names say both. A name that is there already stays.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select tags.id, given.language_code, given.name, public.normalise_tag(given.name)
from (values
  ('Hymn', 'en', 'Hymn'),
  ('Hymn', 'ro', 'Imn religios'),
  ('Hymn', 'sv', 'Psalm'),
  ('Hymn', 'nb', 'Salme'),
  ('Hymn', 'da', 'Salme'),
  ('Hymn', 'de', 'Kirchenlied'),
  ('Hymn', 'fr', 'Cantique'),
  ('Hymn', 'es', 'Himno religioso'),
  ('Hymn', 'it', 'Inno sacro'),
  ('Hymn', 'pt', 'Hino religioso'),
  ('Anthem', 'en', 'Anthem'),
  ('Anthem', 'ro', 'Imn național sau local'),
  ('Anthem', 'sv', 'National- eller hembygdssång'),
  ('Anthem', 'nb', 'Nasjonalsang eller bygdesang'),
  ('Anthem', 'da', 'Nationalsang eller egnssang'),
  ('Anthem', 'de', 'National- oder Regionalhymne'),
  ('Anthem', 'fr', 'Hymne national ou local'),
  ('Anthem', 'es', 'Himno nacional o local'),
  ('Anthem', 'it', 'Inno nazionale o locale'),
  ('Anthem', 'pt', 'Hino nacional ou local'),
  ('Carol', 'en', 'Carol'),
  ('Carol', 'ro', 'Colind'),
  ('Carol', 'sv', 'Julsång'),
  ('Carol', 'nb', 'Julesang'),
  ('Carol', 'da', 'Julesang'),
  ('Carol', 'de', 'Weihnachtslied'),
  ('Carol', 'fr', 'Chant de Noël'),
  ('Carol', 'es', 'Villancico'),
  ('Carol', 'it', 'Canto natalizio'),
  ('Carol', 'pt', 'Canção de Natal')
) as given (tag, language_code, name)
join public.tags on tags.normalised_name = public.normalise_tag(given.tag)
on conflict do nothing;

/* ---------- 2. What the game leaves out ---------- */

insert into public.settings (key, value, is_public, description) values
  ('guess_game_hidden_genres', jsonb_build_array(
    'religion_and_spirituality', 'religious_fiction', 'spiritual_poetry', 'political_poetry',
    'erotica', 'erotic_romance', 'erotic_poetry', 'dark_romance',
    'history', 'military_history', 'true_crime', 'philosophy', 'psychology', 'self_help',
    'health_and_wellbeing', 'parenting_and_family', 'popular_science', 'politics_and_society',
    'cultural_criticism', 'literary_criticism', 'arts_and_music', 'film_and_television', 'sport',
    'business_and_economics', 'writing_and_craft', 'cookery', 'crafts_and_making', 'home_and_garden'),
   false, 'Genres that never appear in Guess the title on the home page, by their short name (S1-E11-113).'),
  ('guess_game_hidden_tags', jsonb_build_array(
    'faith', 'hymn', 'anthem', 'carol', 'mysticism', 'politics', 'national identity', 'homeland',
    'slavery', 'colonialism'),
   false, 'Tags that never appear in Guess the title on the home page, by their English name (S1-E11-113).')
on conflict (key) do nothing;

/* ---------- 3. A paragraph that reads alone ---------- */

/**
 * words_between_spaces: a text as plain words in lower case with one space around each, so one text can
 * be looked up in another word by word ("Ion" is not found in "million").
 * Input: any text. Returns: the words, or one space when there are none. Internal.
 */
create function public.words_between_spaces(words text)
returns text
language sql
immutable
set search_path = ''
as $$
  select ' ' || btrim(regexp_replace(lower(coalesce(words, '')), '[^[:alnum:]]+', ' ', 'g')) || ' ';
$$;
comment on function public.words_between_spaces(text) is
  'Internal: a text as plain lower-case words with one space around each, to look one text up in another (S1-E11-113).';
revoke all on function public.words_between_spaces(text) from public, anon, authenticated;

/**
 * passage_reads_alone: may this paragraph be the puzzle? It must be made of whole sentences and must not
 * give the answer away (Robert, 25 Dec 2026, 10:59 UTC).
 * Inputs: the paragraph as readers see it, the work's title, its author's name, and whether it is verse.
 * Returns: true when it may be shown. Internal (landing_passage()).
 */
create function public.passage_reads_alone(passage text, story_title text, author_name text, is_verse boolean)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select
    -- Step 1: it ends where a sentence ends, closing quotes and brackets allowed after the mark.
    passage ~ '[.!?…]["''”’“»«)\]]*$'
    -- Step 2: prose starts with a capital or a number, opening quotes and dashes allowed before it, and
    -- has 16 words or more, so it says enough to guess from. A line of verse may start with a small
    -- letter, and a short stanza is whole. A bracket first is a stage direction, never the puzzle.
    and passage !~ '^[(\[]'
    and (is_verse
         or (passage ~ '^["''“„‘«»—–¿¡ ]*[[:upper:][:digit:]]'
             and array_length(regexp_split_to_array(btrim(passage), '\s+'), 1) >= 16))
    -- Step 3: the title isn't in it, neither whole nor without what follows a colon or a bracket.
    and strpos(public.words_between_spaces(passage), public.words_between_spaces(story_title)) = 0
    and strpos(public.words_between_spaces(passage),
               public.words_between_spaces(regexp_replace(story_title, '\s*[:;(/].*$', ''))) = 0
    -- Step 4: no part of the author's name is in it as a name, with its capital: the last word at any
    -- length ("Poe"), the others from four letters, so "The" and "de" don't rule out every paragraph.
    and not exists (
      select 1
      from regexp_split_to_table(btrim(regexp_replace(author_name, '[^[:alnum:]]+', ' ', 'g')), ' ')
        with ordinality as parts (word, place)
      where parts.word ~ '^[[:upper:]]'
        and (char_length(parts.word) >= 4
             or parts.place = array_length(regexp_split_to_array(
                  btrim(regexp_replace(author_name, '[^[:alnum:]]+', ' ', 'g')), ' '), 1))
        and strpos(' ' || regexp_replace(passage, '[^[:alnum:]]+', ' ', 'g') || ' ',
                   ' ' || parts.word || ' ') > 0);
$$;
comment on function public.passage_reads_alone(text, text, text, boolean) is
  'Internal: may a paragraph be the puzzle in Guess the title? Whole sentences, without the work''s title or its author''s name (S1-E11-113).';
revoke all on function public.passage_reads_alone(text, text, text, boolean) from public, anon, authenticated;

/* ---------- 4. The passage ---------- */

/**
 * pick_classic_passage: one paragraph of a classic with three titles to choose from.
 * Inputs: the language the reader uses (English fills in when it has too few classics); the slug of the
 * story shown now, so "Another one" never gives the same story twice in a row; opening_only, true for a
 * paragraph from the start of the first chapter, false for one from anywhere in the work.
 * Returns: the passage, its story, author and chapter, and the three choices; null when no classic fits.
 * What it leaves out: works rated above 13+ (above all ages for an opening), hidden, removed, closed to a country or a class, anthems,
 * works without a genre, and the genres and tags on the two lists in Staff ›
 * Settings (S1-E11-113). A chapter with its own rating above 13+ is never quoted.
 * Internal: landing_passage() and first_chapter_passage() are the two ways in.
 */
create function public.pick_classic_passage(wanted_language text, skip_slug text, opening_only boolean)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  with hidden_genres as materialized (
    -- Step 1: the two lists, read once. A list that is missing leaves nothing out.
    select coalesce(array_agg(item.slug), '{}') as slugs
    from jsonb_array_elements_text(public.setting_value('guess_game_hidden_genres')) as item (slug)
  ),
  hidden_tags as materialized (
    select tags.id
    from jsonb_array_elements_text(public.setting_value('guess_game_hidden_tags')) as item (name)
    join public.tags on tags.normalised_name = public.normalise_tag(item.name)
  ),
  candidates as (
    -- Step 2: up to 30 classics in random order, the wanted language first, then English. The CTE is read
    -- more than once below, so Postgres works it out once and every read sees the same 30.
    select stories.id, stories.slug, stories.title, authors.name as author,
      (stories.language_code = wanted_language) as is_wanted, random() as luck
    from public.stories
    join public.classic_authors as authors on authors.id = stories.classic_author_id
    where stories.deleted_at is null and stories.visibility = 'public'
      and stories.first_published_at is not null
      -- A work with a historical note is always 18+ (stories_context_note_is_adult), so it stays out too.
      -- "Read a first chapter now" promises a work for all ages; the game takes 13+ too.
      and (stories.rating = 'all_ages' or (stories.rating = '13_plus' and not opening_only))
      and stories.title_hidden_at is null and not stories.class_only and not stories.is_app_only
      and cardinality(stories.hidden_in_countries) = 0
      and stories.language_code in (wanted_language, 'en')
      -- A classic nobody has given a genre yet could be a sermon, so it waits until it has one.
      and cardinality(stories.genre_slugs) > 0
      and not stories.genre_slugs && (select hidden_genres.slugs from hidden_genres)
      and not exists (select 1 from public.story_tags
                      where story_tags.story_id = stories.id
                        and story_tags.tag_id in (select hidden_tags.id from hidden_tags))
      and not exists (select 1 from public.classic_works
                      where classic_works.story_id = stories.id and classic_works.anthem_kind is not null)
      and not public.is_moderated_away('story', stories.id)
    order by is_wanted desc, luck
    limit 30
  ),
  tries as (
    -- Step 3: the classics to look for a passage in: 12 in the wanted language and 4 in English, so a
    -- language whose chapters hold nothing suitable still gets a passage. Never the one shown now.
    select ranked.*
    from (select candidates.*,
            row_number() over (partition by candidates.is_wanted order by candidates.luck) as place
          from candidates
          where candidates.slug is distinct from skip_slug) as ranked
    where ranked.place <= case when ranked.is_wanted then 12 else 4 end
    order by ranked.is_wanted desc, ranked.luck
  ),
  answer as (
    -- Step 4: one chapter of each, a random one or the first, and one random paragraph of it that reads
    -- alone (of its first ten for an opening). The first classic with such a paragraph wins, and the
    -- others are never opened.
    select tries.id, tries.slug, tries.title, tries.author, tries.is_wanted,
      any_chapter.code, coalesce(any_chapter.published_title, '') as chapter_title, picked.passage
    from tries
    cross join lateral (
      select chapters.code, chapters.published_title, chapters.published_body,
        chapters.layout in ('poem', 'play') as keeps_every_line, chapters.layout = 'poem' as is_verse
      from public.chapters
      where chapters.story_id = tries.id and chapters.status = 'published'
        and chapters.deleted_at is null
        and (coalesce(chapters.own_rating, 'all_ages') = 'all_ages'
             or (chapters.own_rating = '13_plus' and not opening_only))
        and not public.is_moderated_away('chapter', chapters.id)
      order by case when opening_only then chapters.position end, random()
      limit 1
    ) as any_chapter
    cross join lateral (
      -- The paragraphs are shuffled first and read one by one until one fits, so a chapter with
      -- thousands of them stays quick. "offset 0" keeps Postgres from checking them all before it sorts.
      select shuffled.passage
      from (select paragraphs.passage
            from (select * from public.landing_paragraphs(any_chapter.published_body, any_chapter.keeps_every_line)
                  order by place limit case when opening_only then 10 end) as paragraphs
            order by random() offset 0) as shuffled
      where public.passage_reads_alone(shuffled.passage, tries.title, tries.author, any_chapter.is_verse)
      limit 1
    ) as picked
    order by tries.is_wanted desc, tries.luck
    limit 1
  ),
  other_titles as (
    -- Step 5: two other classics from the same 30 for the wrong choices, the passage's language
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
  -- Step 6: the passage and its source, plus the three choices in random order.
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
comment on function public.pick_classic_passage(text, text, boolean) is
  'Internal: a random paragraph of a classic rated up to 13+ that every country may read, without its title or author''s name, with its source and three choices. Genres and tags on the two lists in Staff › Settings stay out (S1-E11-113).';
revoke all on function public.pick_classic_passage(text, text, boolean) from public, anon, authenticated;

/**
 * landing_passage: the passage in Guess the title, for anyone: from any chapter of a classic.
 * Inputs and returns: as pick_classic_passage(). Who may call it: everyone (granted since NEWLOOK-3b).
 */
create or replace function public.landing_passage(wanted_language text default 'en', skip_slug text default null)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select public.pick_classic_passage(wanted_language, skip_slug, false);
$$;
comment on function public.landing_passage(text, text) is
  'The passage in Guess the title, for anyone: a random paragraph from any chapter of a classic, with its source and three choices (NEWLOOK-3b, HERO-1, S1-E11-113).';

/**
 * first_chapter_passage: the opening of a classic for "Read a first chapter now" on landing pages, for
 * anyone: a paragraph near the start of the first chapter, because its button opens chapter 1.
 * Inputs and returns: as pick_classic_passage().
 */
create function public.first_chapter_passage(wanted_language text default 'en', skip_slug text default null)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select public.pick_classic_passage(wanted_language, skip_slug, true);
$$;
comment on function public.first_chapter_passage(text, text) is
  'A paragraph near the start of a classic''s first chapter, for anyone: "Read a first chapter now" on landing pages (LANDING-CTA, S1-E11-113).';
revoke all on function public.first_chapter_passage(text, text) from public;
grant execute on function public.first_chapter_passage(text, text) to anon, authenticated;
