-- SEARCH-2a: typo fixes and "Did you mean" (doc "Search: smart search with typo fixes and
-- meaning", tab Stories; approved as recommended by Robert on 10 Dec 2026, 10:16 UTC). The
-- database half; the screens come in the new look (boards A08b and A08c).
--
-- A reader who types "Pride and Prejudise" should find "Pride and Prejudice" instead of an empty
-- page. Search already folds case and diacritics ("strengarii" finds "Ștrengarii", QA-2a); this
-- adds spelling:
--   story_search_words   each story's distinct folded words (title, blurb, writer names, classic
--                        author, approved tags), kept with story_search_documents
--   search_words         every word any story uses, with how many stories use it, kept by
--                        triggers on story_search_words, with a trigram index for close spellings
--   search_suggestion()  the search with each unknown word swapped for the closest known word;
--                        given only when the corrected search finds a story this reader may see
--                        (listed_stories(), so never a rating above theirs, a blocked writer's
--                        story, a hidden or private one), else null
--   search_writers(), search_tags()  also find a close spelling of a writer's name or a tag
--                        ("arora" finds aurora.v), after the names that contain the words
-- Nothing a person types is stored or logged: the words come only from stories.
-- Who calls it: browse_stories() is unchanged; the search page calls search_suggestion() beside
-- it (SEARCH-2a screens). Tests: 492-search-suggestions.test.sql.

/* ---------- 1. The words stories use ---------- */

/**
 * Table story_search_words: each story's distinct folded words, one row per story and word.
 * Why: search_words counts them, and a story's old words leave the count when its text changes
 * or it is deleted (the rows go with the story). Personal data: none beyond story_search_documents
 * (the writer's handle and pen name, as on the public story page). No user ID: it belongs to the
 * story.
 */
create table public.story_search_words (
  story_id uuid not null references public.stories (id) on delete cascade,
  word text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (story_id, word),
  constraint story_search_words_word_length check (char_length(word) between 3 and 40)
);

comment on table public.story_search_words is
  'kind: platform. Each story''s distinct folded search words, kept with story_search_documents; they feed search_words (SEARCH-2a).';

alter table public.story_search_words enable row level security;

create policy story_search_words_select_staff on public.story_search_words
  for select to authenticated
  using ((select public.staff_may('stories', 'view')));

comment on policy story_search_words_select_staff on public.story_search_words is
  'Allows staff who may view stories to read the words; readers only ever see a suggestion through search_suggestion() (SEARCH-2a).';

grant select on public.story_search_words to authenticated;

/**
 * Table search_words: every word any story uses, with how many stories use it.
 * Why: "Did you mean" looks for the closest known word to one a reader typed, and prefers the
 * word more stories use. Kept by the triggers on story_search_words; nobody writes it directly.
 */
create table public.search_words (
  word text primary key,
  story_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint search_words_word_length check (char_length(word) between 3 and 40),
  constraint search_words_count_not_negative check (story_count >= 0)
);

comment on table public.search_words is
  'kind: platform. Every word a story uses and how many stories use it, for "Did you mean" (SEARCH-2a).';

-- Close spellings ("prejudise" near "prejudice") through the trigram operator.
create index search_words_trigram on public.search_words using gin (word extensions.gin_trgm_ops);

alter table public.search_words enable row level security;

create policy search_words_select_staff on public.search_words
  for select to authenticated
  using ((select public.staff_may('stories', 'view')));

comment on policy search_words_select_staff on public.search_words is
  'Allows staff who may view stories to read the word list; readers only ever see a suggestion through search_suggestion() (SEARCH-2a).';

grant select on public.search_words to authenticated;

-- count_search_word: keeps search_words.story_count in step with story_search_words.
-- Inputs: the trigger row. Returns: null (an after trigger). Errors: none.
-- Where it fits: after each insert into or delete from story_search_words, including the rows a
--   deleted story takes with it.
create or replace function public.count_search_word()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    -- Step 1: one more story uses the word.
    insert into public.search_words (word, story_count) values (new.word, 1)
    on conflict (word) do update
      set story_count = public.search_words.story_count + 1, updated_at = now();
  else
    -- Step 2: one story fewer; a word no story uses leaves the list.
    update public.search_words set story_count = story_count - 1, updated_at = now()
    where search_words.word = old.word;
    delete from public.search_words where search_words.word = old.word and search_words.story_count <= 0;
  end if;
  return null;
end;
$$;

comment on function public.count_search_word() is
  'Internal: keeps search_words counts in step with story_search_words (SEARCH-2a).';

revoke all on function public.count_search_word() from public;

create trigger story_search_words_count
  after insert or delete on public.story_search_words
  for each row execute function public.count_search_word();

-- search_words_of: the distinct words of a folded text that "Did you mean" may offer.
-- Inputs: the folded text. Returns: its words of 3 to 40 letters, numbers left out.
-- Errors: none. Where it fits: refresh_story_search_document().
create or replace function public.search_words_of(folded text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select coalesce(array_agg(distinct pieces.word), '{}')
  from regexp_split_to_table(coalesce(folded, ''), '[^[:alnum:]]+') as pieces(word)
  where char_length(pieces.word) between 3 and 40
    and pieces.word !~ '^[0-9]+$';
$$;

comment on function public.search_words_of(text) is
  'Internal: the distinct words of a folded text, 3 to 40 letters, numbers left out (SEARCH-2a).';

revoke all on function public.search_words_of(text) from public;

/**
 * refresh_story_search_document: rebuilds one story's search row, as in QA-2a, and now its words.
 * Inputs: target_story_id. Returns: nothing. Errors: none.
 * Where it fits: every trigger that changes what a story is found by.
 */
create or replace function public.refresh_story_search_document(target_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  folded text;
  new_words text[];
begin
  -- Step 1: the same text search has always used (story_search_text(), S1-E5-04).
  folded := coalesce(public.story_search_text(target_story_id), '');
  -- Step 2: keep it with its Romanian and English word index.
  insert into public.story_search_documents (story_id, search_text, document)
  select stories.id, folded,
         to_tsvector('pg_catalog.romanian', folded) || to_tsvector('pg_catalog.english', folded)
  from public.stories where stories.id = target_story_id
  on conflict (story_id) do update
    set search_text = excluded.search_text, document = excluded.document, updated_at = now();
  -- Step 3 (SEARCH-2a): its words for "Did you mean": old ones out, new ones in (the triggers
  -- on story_search_words keep the counts).
  new_words := public.search_words_of(folded);
  delete from public.story_search_words
  where story_search_words.story_id = target_story_id and not (story_search_words.word = any (new_words));
  insert into public.story_search_words (story_id, word)
  select stories.id, wanted.word
  from public.stories cross join unnest(new_words) as wanted(word)
  where stories.id = target_story_id
  on conflict (story_id, word) do nothing;
end;
$$;

-- Step 4: every story's words now, from the search rows already kept.
insert into public.story_search_words (story_id, word)
select documents.story_id, wanted.word
from public.story_search_documents as documents
cross join unnest(public.search_words_of(documents.search_text)) as wanted(word)
on conflict (story_id, word) do nothing;

/* ---------- 2. Did you mean ---------- */

-- closest_search_word: the known word closest to one a reader typed.
-- Inputs: the folded word. Returns: the word itself when a story uses it; the closest known
--   spelling (trigram similarity, then the word more stories use); or null when none is close.
-- Errors: none. Where it fits: search_suggestion().
create or replace function public.closest_search_word(folded_word text)
returns text
language sql
stable
security definer
set search_path = ''
-- pg_trgm's % operator uses this: 0.3 lets one wrong letter in a short word through.
set pg_trgm.similarity_threshold = 0.3
as $$
  select coalesce(
    (select search_words.word from public.search_words where search_words.word = folded_word),
    (select search_words.word from public.search_words
     where search_words.word operator(extensions.%) folded_word
       and abs(char_length(search_words.word) - char_length(folded_word)) <= 2
     order by extensions.similarity(search_words.word, folded_word) desc,
              search_words.story_count desc, search_words.word
     limit 1));
$$;

comment on function public.closest_search_word(text) is
  'Internal: the known story word closest to a typed word, or null (SEARCH-2a).';

revoke all on function public.closest_search_word(text) from public;

-- corrected_search_word: one typed word as "Did you mean" would put it.
-- Inputs: the word as typed. Returns: the word as typed when it is known, short, a number or has
--   no close spelling; else the closest known word, with a capital when the typed word had one.
-- Errors: none. Where it fits: search_suggestion().
create or replace function public.corrected_search_word(typed_word text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  folded text := public.search_fold(typed_word);
  closest text;
begin
  -- Step 1: words too short to correct, numbers and punctuation stay as typed.
  if char_length(folded) < 3 or folded !~ '^[[:alpha:]]+$' then
    return typed_word;
  end if;
  -- Step 2: a known word stays as typed; an unknown one with no close spelling too.
  closest := public.closest_search_word(folded);
  if closest is null or closest = folded then
    return typed_word;
  end if;
  -- Step 3: the closest spelling, capitalised like the typed word ("Prejudise" → "Prejudice").
  if left(typed_word, 1) <> lower(left(typed_word, 1)) then
    return upper(left(closest, 1)) || substr(closest, 2);
  end if;
  return closest;
end;
$$;

comment on function public.corrected_search_word(text) is
  'Internal: a typed word, or the closest known spelling of it (SEARCH-2a).';

revoke all on function public.corrected_search_word(text) from public;

/**
 * search_suggestion: "Did you mean …?" for a search.
 * Inputs: term, the words as the reader typed them.
 * Returns: the search with each unknown word swapped for the closest word stories use, only when
 *   that changed something and the corrected search finds at least one story this reader may see
 *   (listed_stories(): their ratings, blocks, moderation, visibility, country); else null.
 * Errors: none; a term of under 2 letters has no suggestion.
 * Where it fits: the search page, beside browse_stories('search', …) (SEARCH-2a screens). It
 *   stores nothing about the term.
 */
create or replace function public.search_suggestion(term text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  typed_words text[];
  corrected text;
begin
  -- Step 1: nothing to suggest for a very short or very long term.
  if char_length(public.search_fold(term)) < 2 or char_length(term) > 200 then
    return null;
  end if;
  -- Step 2: each word as typed, at most 12, then each one corrected.
  typed_words := (regexp_split_to_array(btrim(term), '\s+'))[1:12];
  select string_agg(public.corrected_search_word(typed.word), ' ' order by typed.position)
  into corrected
  from unnest(typed_words) with ordinality as typed(word, position);
  -- Step 3: no change, no suggestion.
  if corrected is null or public.search_fold(corrected) = public.search_fold(term) then
    return null;
  end if;
  -- Step 4: only a suggestion that finds a story this reader may see (doc safety rule 2).
  if not exists (select 1 from public.listed_stories('search', corrected, null, null, null)) then
    return null;
  end if;
  return corrected;
end;
$$;

comment on function public.search_suggestion(text) is
  'Did you mean: the search with unknown words swapped for the closest words stories use, only when it finds a story the reader may see (SEARCH-2a).';

revoke all on function public.search_suggestion(text) from public;
grant execute on function public.search_suggestion(text) to anon, authenticated;

/* ---------- 3. Writers and tags by a close spelling ---------- */

-- search_name_is_close: whether a typed term is a close spelling of a name.
-- Inputs: the folded term and the folded name. Returns: true when the term has 4 letters or more
--   and matches part of the name closely ("arora" in "aurora.v"). Errors: none.
-- Where it fits: search_writers() and search_tags().
create or replace function public.search_name_is_close(folded_term text, folded_name text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select char_length(folded_term) >= 4
    and extensions.word_similarity(folded_term, coalesce(folded_name, '')) >= 0.5;
$$;

comment on function public.search_name_is_close(text, text) is
  'Internal: whether a typed term is a close spelling of part of a name (SEARCH-2a).';

revoke all on function public.search_name_is_close(text, text) from public;

/**
 * search_writers: writers whose username or pen name answers a search, as in S1-E5-04, and now
 * also a close spelling of either (SEARCH-2a). Names that contain the term come first.
 * Inputs: term, page_size (1 to 60), page_offset. Returns: { total, writers: [...] }.
 * Errors: invalid_parameter_value for a page before the first writer.
 * Where it fits: the Writers tab of Search.
 */
create or replace function public.search_writers(term text, page_size integer default 21, page_offset integer default 0)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  wanted_rows integer := least(greatest(coalesce(page_size, 21), 1), 60);
  folded text := public.search_fold(term);
  total integer;
  page jsonb;
begin
  -- Step 1: a term of at least 2 letters and a page that starts at 0 or later.
  if coalesce(page_offset, 0) < 0 then
    raise exception 'The page can''t start before the first writer.' using errcode = 'invalid_parameter_value';
  end if;
  if char_length(folded) < 2 then
    return jsonb_build_object('total', 0, 'writers', '[]'::jsonb);
  end if;
  -- Step 2: the writers of the stories this reader may see, whose names contain the term or are
  -- a close spelling of it; then the count and one page, best match first.
  with found_writers as (
    select profiles.handle, public.display_name(profiles.handle, profiles.pen_name) as display_name,
      public.bio_for_caller(profiles) as bio, count(*)::integer as story_count,
      (public.search_fold(profiles.handle) like folded || '%'
        or public.search_fold(profiles.pen_name) like folded || '%') as starts_with,
      (public.search_fold(profiles.handle) like public.search_like_pattern(term)
        or public.search_fold(profiles.pen_name) like public.search_like_pattern(term)) as contains
    from public.listed_stories('popular', null, null, null, null) as visible
    join public.profiles on profiles.id = visible.user_id
    where not public.is_moderated_away('profile', profiles.id)
      and (public.search_fold(profiles.handle) like public.search_like_pattern(term)
        or public.search_fold(profiles.pen_name) like public.search_like_pattern(term)
        -- SEARCH-2a: a close spelling ("arora" finds aurora.v).
        or public.search_name_is_close(folded, public.search_fold(profiles.handle))
        or public.search_name_is_close(folded, public.search_fold(profiles.pen_name)))
    group by profiles.id
  ),
  ordered as (
    select found_writers.*, row_number() over (order by found_writers.contains desc,
      found_writers.starts_with desc, found_writers.story_count desc, found_writers.handle) as position
    from found_writers
  )
  select (select count(*)::integer from found_writers),
    coalesce((select jsonb_agg(jsonb_build_object('handle', ordered.handle, 'display_name', ordered.display_name,
        'bio', ordered.bio, 'story_count', ordered.story_count) order by ordered.position)
      from ordered where ordered.position > coalesce(page_offset, 0)
        and ordered.position <= coalesce(page_offset, 0) + wanted_rows), '[]'::jsonb)
  into total, page;
  return jsonb_build_object('total', total, 'writers', page);
end;
$$;

comment on function public.search_writers(text, integer, integer) is
  'Writers whose username or pen name answers a search, or is a close spelling of it, with a story the reader may see (S1-E5-04, SEARCH-2a).';

/**
 * search_tags: approved tags whose name in any language answers a search, as in S1-E5-04, and
 * now also a close spelling of one (SEARCH-2a). Names that contain the term come first.
 * Inputs: term, page_size (1 to 60), page_offset. Returns: { total, tags: [...] }.
 * Errors: invalid_parameter_value for a page before the first tag.
 * Where it fits: the Tags tab of Search.
 */
create or replace function public.search_tags(term text, page_size integer default 21, page_offset integer default 0)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  wanted_rows integer := least(greatest(coalesce(page_size, 21), 1), 60);
  folded text := public.search_fold(term);
  total integer;
  page jsonb;
begin
  -- Step 1: a term of at least 2 letters and a page that starts at 0 or later.
  if coalesce(page_offset, 0) < 0 then
    raise exception 'The page can''t start before the first tag.' using errcode = 'invalid_parameter_value';
  end if;
  if char_length(folded) < 2 then
    return jsonb_build_object('total', 0, 'tags', '[]'::jsonb);
  end if;
  -- Step 2: approved tags with a matching or closely spelled name in any language, counted over
  -- the visible stories; then the count and one page, names that contain the term first.
  with found_tags as (
    select tags.name, count(*)::integer as story_count,
      (tags.normalised_name like public.search_like_pattern(term)
        or exists (select 1 from public.tag_names
          where tag_names.tag_id = tags.id and tag_names.normalised_name like public.search_like_pattern(term))) as contains
    from public.tags
    join public.story_tags on story_tags.tag_id = tags.id
    join public.listed_stories('popular', null, null, null, null) as visible on visible.id = story_tags.story_id
    where tags.status = 'approved'
      and (tags.normalised_name like public.search_like_pattern(term)
        or public.search_name_is_close(folded, tags.normalised_name)
        or exists (select 1 from public.tag_names
          where tag_names.tag_id = tags.id
            and (tag_names.normalised_name like public.search_like_pattern(term)
              or public.search_name_is_close(folded, tag_names.normalised_name))))
    group by tags.id, tags.name
  ),
  ordered as (
    select found_tags.*, row_number() over (order by found_tags.contains desc,
      found_tags.story_count desc, found_tags.name) as position
    from found_tags
  )
  select (select count(*)::integer from found_tags),
    coalesce((select jsonb_agg(jsonb_build_object('name', ordered.name, 'story_count', ordered.story_count)
        order by ordered.position)
      from ordered where ordered.position > coalesce(page_offset, 0)
        and ordered.position <= coalesce(page_offset, 0) + wanted_rows), '[]'::jsonb)
  into total, page;
  return jsonb_build_object('total', total, 'tags', page);
end;
$$;

comment on function public.search_tags(text, integer, integer) is
  'Approved tags whose name in any language answers a search, or is a close spelling of it, with the stories the reader may see (S1-E5-04, SEARCH-2a).';
