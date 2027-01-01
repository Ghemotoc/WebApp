-- Migration: "Guess the title" shows only text from the story (story S1-E5-54).
--
-- What was wrong: 5 of 120 passages Anna read on the live page were notes, a list of chapters or a
-- dedication, because any chapter of a classic could be picked.
-- What it does:
--   1. Adds the setting guess_game_hidden_chapters: words in the title of a chapter that isn't the
--      story itself, in ten languages. The owner and admins change it on Staff › Settings › Content.
--   2. Changes passage_reads_alone(): a paragraph with a note mark, a row of dots from a list of
--      chapters or words about the printed book is never the puzzle.
--   3. Changes pick_classic_passage(): chapters with one of those words in the title stay out.
--
-- A Prologue or an Epilogue is part of the story, so neither word is on the list.
-- Who decided: Oscar (build order), 1 Jan 2027, after Anna's reading. The chapters stay on the site:
-- only the game and "Read a first chapter now" leave them out.
-- No table, column or policy changes. Rollback: put both functions of
-- 20270205101557 back and delete the setting.
-- Tested in: supabase/tests/database/739-guess-game-story-only.test.sql.

/* ---------- 1. Chapters that are not the story ---------- */

insert into public.settings (key, value, is_public, description) values
  ('guess_game_hidden_chapters', to_jsonb(array[
    -- English.
    'contents', 'table of contents', 'list of illustrations', 'notes', 'note', 'footnotes', 'footnote',
    'endnotes', 'dedication', 'preface', 'prefatory', 'advertisement', 'foreword', 'afterword',
    'introduction', 'introductory', 'glossary', 'index', 'appendix', 'appendices', 'bibliography',
    -- Romanian, with the older letters ş and ţ and without marks too.
    'cuprins', 'cuprinsul', 'tabla de materii', 'notă', 'dedicație', 'dedicaţie', 'dedicatie',
    'prefață', 'prefaţă', 'prefata', 'precuvântare', 'cuvânt înainte', 'cuvînt înainte', 'introducere',
    'glosar', 'indice', 'anexă', 'anexe', 'bibliografie', 'postfață', 'postfaţă',
    -- Swedish.
    'innehåll', 'innehållsförteckning', 'noter', 'anmärkningar', 'fotnoter', 'dedikation', 'tillägnan',
    'förord', 'företal', 'efterord', 'inledning', 'introduktion', 'ordlista', 'ordförklaringar',
    'register', 'bilaga', 'bilagor',
    -- Norwegian and Danish.
    'innhold', 'innholdsfortegnelse', 'indhold', 'indholdsfortegnelse', 'fodnoter', 'anmerkninger',
    'anmærkninger', 'dedikasjon', 'tilegnelse', 'forord', 'fortale', 'etterord', 'innledning',
    'indledning', 'introduksjon', 'ordliste', 'ordforklaringer', 'tillegg', 'tillæg', 'vedlegg',
    'bilag',
    -- German.
    'inhalt', 'inhaltsverzeichnis', 'anmerkung', 'anmerkungen', 'fußnoten', 'fussnoten', 'widmung',
    'zueignung', 'vorwort', 'vorrede', 'nachwort', 'einleitung', 'einführung', 'glossar',
    'worterklärungen', 'sachregister', 'namenregister', 'anhang', 'literaturverzeichnis',
    -- French.
    'table des matières', 'sommaire', 'dédicace', 'préface', 'avant propos', 'avertissement',
    'glossaire', 'appendice', 'annexe', 'annexes', 'postface', 'bibliographie',
    -- Spanish.
    'índice', 'contenido', 'tabla de contenidos', 'nota', 'notas', 'dedicatoria', 'prefacio',
    'introducción', 'glosario', 'apéndice', 'apéndices', 'anexo', 'bibliografía',
    -- Italian.
    'sommario', 'dedica', 'prefazione', 'postfazione', 'introduzione', 'avvertenza', 'glossario',
    'bibliografia',
    -- Portuguese.
    'sumário', 'conteúdo', 'dedicatória', 'prefácio', 'posfácio', 'introdução', 'advertência',
    'glossário', 'apêndice', 'anexos']),
   false, 'Words in the title of a chapter that never appears in Guess the title, such as Notes or Preface (S1-E5-54).')
on conflict (key) do nothing;

/* ---------- 2. A paragraph of the story itself ---------- */

/**
 * passage_reads_alone: may this paragraph be the puzzle? It must be made of whole sentences and must not
 * give the answer away (Robert, 25 Dec 2026, 10:59 UTC).
 * Since S1-E5-54 it must also come from the story itself, not from a note, a list of chapters or words
 * about the printed book.
 * Inputs: the paragraph as readers see it, the work's title, its author's name, and whether it is verse.
 * Returns: true when it may be shown. Internal (landing_passage()).
 */
create or replace function public.passage_reads_alone(passage text, story_title text, author_name text, is_verse boolean)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select
    -- Step 1: it ends where a sentence ends, closing quotes and brackets allowed after the mark.
    passage ~ '[.!?…]["''”’“»«)\]]*$'
    -- and it holds no note mark ("[43]", "{7}", "12. See page 4") and no row of dots from a list of
    -- chapters (S1-E5-54).
    and passage !~ '[\[{(]\s*[0-9]{1,4}\s*[\])}]'
    and passage !~ '^[*†‡§¹²³⁴⁵⁶⁷⁸⁹]'
    and passage !~ '^[0-9]{1,4}\s*[.):\]]'
    and passage !~ '[.·_]{5,}|([.·] ){5,}'
    -- and it doesn't speak about the printed book instead of telling the story: its edition, its
    -- text or its notes, in the ten languages (S1-E5-54; Oscar, 1 Jan 2027).
    and public.words_between_spaces(passage) !~ (' ('
      || 'editions?|footnotes?|paragraphs?|this text|original text|text of this|transcribers?|gutenberg|wikisource'
      || '|ediți[aei]|ediţi[aei]|ediției|paragraful(ui)?|textul original|textul de față'
      || '|upplagan?|utgåvan?|fotnot(en|er)?|stycket ovan|denna text'
      || '|utgaven?|udgaven?|opplaget?|oplaget?|fodnoten?|fodnoter|fotnote|avsnittet|afsnittet|denne teksten?|denne tekst'
      || '|ausgaben?|auflagen?|fußnoten?|dieser text|diesem text|originaltext|textes'
      || '|éditions?|paragraphes?|ce texte|texte original'
      || '|edición|ediciones|párrafos?|este texto|texto original'
      || '|edizion[ei]|paragraf[oi]|questo testo|testo originale'
      || '|edição|edições|parágrafos?|rodapé'
      || ') ')
    -- and it isn't a list of chapters: the word comes at most once, as in "that chapter of my life".
    and public.words_between_spaces(passage) !~ ' (chapters?|capitol(e|ul|ele|[oi])?|kapit(el|let|len|lerna)|chapitres?|capítulos?) (.* )?(chapters?|capitol(e|ul|ele|[oi])?|kapit(el|let|len|lerna)|chapitres?|capítulos?) '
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
  'Internal: may a paragraph be the puzzle in Guess the title? Whole sentences, without the work''s title or its author''s name, and no note or word about the printed book (S1-E11-113, S1-E5-54).';

/* ---------- 3. A chapter of the story itself ---------- */

/**
 * pick_classic_passage: one paragraph of a classic with three titles to choose from.
 * Inputs: the language the reader uses (English fills in when it has too few classics); the slug of the
 * story shown now, so "Another one" never gives the same story twice in a row; opening_only, true for a
 * paragraph from the start of the first chapter, false for one from anywhere in the work.
 * Returns: the passage, its story, author and chapter, and the three choices; null when no classic fits.
 * Chapters whose title says Notes, Contents, Preface and the like stay out too (S1-E5-54; the list is the
 * setting guess_game_hidden_chapters), so an opening comes from the first chapter of the story itself.
 * What it leaves out: works rated above 13+ (above all ages for an opening), hidden, removed, closed to a country or a class, anthems,
 * works without a genre, and the genres and tags on the two lists in Staff ›
 * Settings (S1-E11-113). A chapter with its own rating above 13+ is never quoted.
 * Internal: landing_passage() and first_chapter_passage() are the two ways in.
 */
create or replace function public.pick_classic_passage(wanted_language text, skip_slug text, opening_only boolean)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  with hidden_genres as materialized (
    -- Step 1: the lists, read once. A list that is missing leaves nothing out.
    select coalesce(array_agg(item.slug), '{}') as slugs
    from jsonb_array_elements_text(public.setting_value('guess_game_hidden_genres')) as item (slug)
  ),
  hidden_tags as materialized (
    select tags.id
    from jsonb_array_elements_text(public.setting_value('guess_game_hidden_tags')) as item (name)
    join public.tags on tags.normalised_name = public.normalise_tag(item.name)
  ),
  hidden_chapters as materialized (
    -- The words for chapters that aren't the story itself, such as Notes or Preface, as one pattern of
    -- whole words (S1-E5-54). An empty or missing list gives null, and then no chapter is left out.
    select ' (' || string_agg(btrim(public.words_between_spaces(item.word)), '|') || ') ' as pattern
    from jsonb_array_elements_text(public.setting_value('guess_game_hidden_chapters')) as item (word)
    where public.words_between_spaces(item.word) ~ '[[:alnum:]]'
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
        and coalesce(public.words_between_spaces(chapters.published_title)
                       !~ (select hidden_chapters.pattern from hidden_chapters), true)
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
  'Internal: a random paragraph of a classic rated up to 13+ that every country may read, without its title or author''s name, with its source and three choices. Genres and tags on the two lists in Staff › Settings stay out (S1-E11-113, S1-E5-54).';
