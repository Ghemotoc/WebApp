/*
 * Migration: American spelling (S1-E18-19; epic S1-E18; Robert, 23 Dec 2026, 07:38 UTC).
 *
 * What it does:
 * - search, tags and tag pages treat both English spellings as one word: "color" finds "colour",
 *   and a writer who types "humour" gets the tag Humor, not a second tag;
 * - the genres Cosy mystery and Cosy fantasy, the mood Cosy and the tags Humour, Honour and
 *   Neighbours take their American names. Their keys stay, so no address of a genre or mood moves;
 * - the English texts of Help, guides, the questions and the landing pages get a new version with
 *   American words. Older versions stay, so staff can restore them.
 * What it never touches: members' stories, classics, legal pages, Romanian texts, drafts and
 * addresses. Running it again changes nothing, because no British word is left.
 * Who reads the result: the search page, /discover, server/list-page-head.ts (which forwards an old
 * tag address) and every public page.
 */

/**
 * The spellings of English words that differ, as the start of a word: "colour" also covers
 * "colours" and "colourful". Internal: read by english_spellings() and by step 4 below.
 *
 * @returns one row for each pair, in lower case
 */
create or replace function public.english_spelling_pairs()
returns table (british text, american text)
language sql
immutable
set search_path = ''
as $$
  select pairs.british, pairs.american
  from (values
    ('armour', 'armor'), ('behaviour', 'behavior'), ('catalogue', 'catalog'),
    ('centre', 'center'), ('colour', 'color'), ('cosi', 'cozi'), ('cosy', 'cozy'),
    ('defence', 'defense'), ('favour', 'favor'), ('flavour', 'flavor'), ('grey', 'gray'),
    ('harbour', 'harbor'), ('honour', 'honor'), ('humour', 'humor'), ('jewellery', 'jewelry'),
    ('labour', 'labor'), ('licence', 'license'), ('neighbour', 'neighbor'),
    ('organisa', 'organiza'), ('organise', 'organize'),
    ('organisi', 'organizi'), ('parlour', 'parlor'), ('personalis', 'personaliz'),
    ('programme', 'program'), ('recognis', 'recogniz'), ('rumour', 'rumor'),
    ('saviour', 'savior'), ('theatre', 'theater'), ('traveller', 'traveler'),
    ('vapour', 'vapor')
  ) as pairs (british, american);
$$;
comment on function public.english_spelling_pairs() is
  'Internal: the starts of English words that American and British writers spell differently (S1-E18-19).';
revoke all on function public.english_spelling_pairs() from public, anon, authenticated;

/**
 * A folded text in both English spellings.
 *
 * @param folded_text a search term or a tag name, already in lower case without accents
 * @returns the text as it came first, then its American and British spelling when they differ from
 *   it. A text without such a word comes back alone.
 */
create or replace function public.english_spellings(folded_text text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  american_text text := folded_text;
  british_text text := folded_text;
  pair record;
  spellings text[] := array[folded_text];
begin
  -- Step 1: each word that starts with a known pair, in one spelling and in the other. A "d" or
  -- "r" right after it makes another word ("programmer", "centred"), which stays; an "m" or a "u"
  -- means the word is British already ("programme", "catalogue").
  for pair in select * from public.english_spelling_pairs() loop
    american_text := regexp_replace(american_text, '\m' || pair.british || '(?![dr])', pair.american, 'g');
    british_text := regexp_replace(british_text, '\m' || pair.american || '(?![drmu])', pair.british, 'g');
  end loop;
  -- Step 2: only the spellings that add something.
  if american_text <> folded_text then
    spellings := spellings || american_text;
  end if;
  if british_text <> folded_text then
    spellings := spellings || british_text;
  end if;
  return spellings;
end;
$$;
comment on function public.english_spellings(text) is
  'Internal: a folded text as typed, then in American and British spelling where they differ (S1-E18-19).';
revoke all on function public.english_spellings(text) from public, anon, authenticated;

/**
 * The "contains" patterns of a search term, one for each English spelling of it.
 *
 * @param term what the reader typed
 * @returns the patterns for "like any (…)"
 */
create or replace function public.search_like_patterns(term text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array_agg(public.search_like_pattern(spelled.word))
  from unnest(public.english_spellings(public.search_fold(term))) as spelled (word);
$$;
comment on function public.search_like_patterns(text) is
  'Internal: a search term as literal "contains" patterns, one for each English spelling (S1-E18-19).';
revoke all on function public.search_like_patterns(text) from public, anon, authenticated;

/* Step 1: search and tags read both spellings. Each function is as before, plus the marked lines. */

create or replace function public.search_query(term text)
returns tsquery
language plpgsql immutable
set search_path = ''
as $$
declare
  -- S1-E18-19: the term as typed, then its American and British spelling when they differ, so
  -- "color" also finds a story that says "colour".
  spellings text[] := public.english_spellings(public.search_fold(term));
  spelling text;
  combined tsquery := websearch_to_tsquery('pg_catalog.simple', spellings[1]);
  dictionary regconfig;
begin
  -- Step 1: Romanian and English first, as before, then every other dictionary. A word that is
  -- a stop word in one language simply adds nothing for it.
  foreach dictionary in array array[
    'pg_catalog.romanian', 'pg_catalog.english', 'pg_catalog.arabic', 'pg_catalog.armenian',
    'pg_catalog.basque', 'pg_catalog.catalan', 'pg_catalog.danish', 'pg_catalog.dutch',
    'pg_catalog.finnish', 'pg_catalog.french', 'pg_catalog.german', 'pg_catalog.greek',
    'pg_catalog.hindi', 'pg_catalog.hungarian', 'pg_catalog.indonesian', 'pg_catalog.irish',
    'pg_catalog.italian', 'pg_catalog.lithuanian', 'pg_catalog.nepali', 'pg_catalog.norwegian',
    'pg_catalog.portuguese', 'pg_catalog.russian', 'pg_catalog.serbian', 'pg_catalog.spanish',
    'pg_catalog.swedish', 'pg_catalog.tamil', 'pg_catalog.turkish', 'pg_catalog.yiddish'
  ]::regconfig[] loop
    combined := combined || websearch_to_tsquery(dictionary, spellings[1]);
  end loop;
  -- Step 2 (S1-E18-19): another English spelling only needs the plain and the English word forms.
  foreach spelling in array spellings[2:] loop
    combined := combined || websearch_to_tsquery('pg_catalog.simple', spelling)
      || websearch_to_tsquery('pg_catalog.english', spelling);
  end loop;
  return combined;
end;
$$;

create or replace function public.search_filter_words()
returns table(phrase text, kind text, filter_value text)
language sql stable
set search_path = ''
as $_$
  -- Genres: the English and Romanian names, and the English plural of a one-word name
  -- ("mysteries", "romances").
  -- S1-E18-19: each name in both English spellings ("cozy mystery", "cosy mystery").
  select spelled.name, 'genre', names.slug
  from (
    select genres.slug, genres.name_en as name from public.genres
    union all
    select genres.slug, genres.name_ro from public.genres
    union all
    select genres.slug,
           case when genres.name_en ~ 'y$' then regexp_replace(genres.name_en, 'y$', 'ies')
                else genres.name_en || 's' end
    from public.genres
    where genres.name_en !~ '\s' and genres.name_en !~ 's$'
  ) as names
  cross join lateral unnest(public.english_spellings(public.search_fold(names.name))) as spelled (name)
  union all
  -- Languages: the English name, the Romanian name and the language's own name.
  select public.search_fold(languages.name), 'language', languages.code
  from (values
    ('en', 'English'), ('en', 'engleză'), ('en', 'engleza'),
    ('ro', 'Romanian'), ('ro', 'română'), ('ro', 'româna'),
    ('fr', 'French'), ('fr', 'franceză'), ('fr', 'français'),
    ('de', 'German'), ('de', 'germană'), ('de', 'Deutsch'),
    ('es', 'Spanish'), ('es', 'spaniolă'), ('es', 'español'),
    ('it', 'Italian'), ('it', 'italiană'), ('it', 'italiano'),
    ('pt', 'Portuguese'), ('pt', 'portugheză'), ('pt', 'português'),
    ('sv', 'Swedish'), ('sv', 'suedeză'), ('sv', 'svenska'),
    ('da', 'Danish'), ('da', 'daneză'), ('da', 'dansk'),
    ('nb', 'Norwegian'), ('nb', 'norvegiană'), ('nb', 'norsk'),
    ('fi', 'Finnish'), ('fi', 'finlandeză'), ('fi', 'suomi'),
    ('nl', 'Dutch'), ('nl', 'olandeză'), ('nl', 'Nederlands'),
    ('pl', 'Polish'), ('pl', 'poloneză'), ('pl', 'polski'),
    ('cs', 'Czech'), ('cs', 'cehă'), ('cs', 'čeština'),
    ('hu', 'Hungarian'), ('hu', 'maghiară'), ('hu', 'magyar'),
    ('el', 'Greek'), ('el', 'greacă'),
    ('ru', 'Russian'), ('ru', 'rusă'),
    ('uk', 'Ukrainian'), ('uk', 'ucraineană'),
    ('bg', 'Bulgarian'), ('bg', 'bulgară'),
    ('sr', 'Serbian'), ('sr', 'sârbă'),
    ('hr', 'Croatian'), ('hr', 'croată'),
    ('tr', 'Turkish'), ('tr', 'turcă'), ('tr', 'Türkçe'),
    ('ar', 'Arabic'), ('ar', 'arabă'),
    ('he', 'Hebrew'), ('he', 'ebraică'),
    ('fa', 'Persian'), ('fa', 'persană'),
    ('hi', 'Hindi'),
    ('ja', 'Japanese'), ('ja', 'japoneză'),
    ('zh', 'Chinese'), ('zh', 'chineză'),
    ('ko', 'Korean'), ('ko', 'coreeană'),
    ('la', 'Latin'), ('la', 'latină'),
    ('ga', 'Irish'), ('ga', 'irlandeză'),
    ('is', 'Icelandic'), ('is', 'islandeză')
  ) as languages (code, name)
  union all
  -- Categories, lengths, status, ratings and joining words, in English and Romanian. A length is
  -- the Search page's Length filter: short is under 10 chapters, long 10 or more.
  select public.search_fold(words.phrase), words.kind, words.filter_value
  from (values
    ('poetry', 'category', 'poetry'), ('poems', 'category', 'poetry'),
    ('poem', 'category', 'poetry'), ('poezie', 'category', 'poetry'),
    ('poezii', 'category', 'poetry'), ('poeme', 'category', 'poetry'),
    ('plays', 'category', 'plays'), ('theatre', 'category', 'plays'),
    ('theater', 'category', 'plays'),
    ('teatru', 'category', 'plays'), ('piese de teatru', 'category', 'plays'),
    ('non-fiction', 'category', 'nonfiction_essays'), ('nonfiction', 'category', 'nonfiction_essays'),
    ('essays', 'category', 'nonfiction_essays'), ('non-ficțiune', 'category', 'nonfiction_essays'),
    ('eseuri', 'category', 'nonfiction_essays'),
    ('fiction', 'category', 'fiction'), ('ficțiune', 'category', 'fiction'),
    ('short', 'length', 'short'), ('scurt', 'length', 'short'), ('scurtă', 'length', 'short'),
    ('scurte', 'length', 'short'), ('scurți', 'length', 'short'),
    ('long', 'length', 'long'), ('lung', 'length', 'long'), ('lungă', 'length', 'long'),
    ('lungi', 'length', 'long'),
    ('finished', 'completion', 'completed'), ('completed', 'completion', 'completed'),
    ('complete', 'completion', 'completed'), ('ended', 'completion', 'completed'),
    ('terminat', 'completion', 'completed'), ('terminată', 'completion', 'completed'),
    ('terminate', 'completion', 'completed'), ('încheiat', 'completion', 'completed'),
    ('încheiată', 'completion', 'completed'), ('finalizat', 'completion', 'completed'),
    ('finalizată', 'completion', 'completed'), ('finalizate', 'completion', 'completed'),
    ('completă', 'completion', 'completed'),
    ('ongoing', 'completion', 'ongoing'), ('unfinished', 'completion', 'ongoing'),
    ('in progress', 'completion', 'ongoing'), ('în curs', 'completion', 'ongoing'),
    ('neterminat', 'completion', 'ongoing'), ('neterminată', 'completion', 'ongoing'),
    ('neterminate', 'completion', 'ongoing'),
    -- Ratings: only phrases that name a rating, never a theme word ("young adult" is a genre).
    ('adult', 'rating', '18_plus'), ('adults', 'rating', '18_plus'),
    ('for adults', 'rating', '18_plus'), ('18+', 'rating', '18_plus'),
    ('pentru adulți', 'rating', '18_plus'), ('adulți', 'rating', '18_plus'),
    ('16+', 'rating', '16_plus'), ('13+', 'rating', '13_plus'),
    ('all ages', 'rating', 'all_ages'), ('for everyone', 'rating', 'all_ages'),
    ('toate vârstele', 'rating', 'all_ages'), ('pentru toate vârstele', 'rating', 'all_ages'),
    -- Joining words: dropped once a filter is read, so "fantasy in french about dragons"
    -- searches for "dragons".
    ('in', 'filler', null), ('about', 'filler', null), ('with', 'filler', null),
    ('a', 'filler', null), ('an', 'filler', null), ('the', 'filler', null),
    ('of', 'filler', null), ('on', 'filler', null), ('and', 'filler', null),
    ('story', 'filler', null), ('stories', 'filler', null), ('book', 'filler', null),
    ('books', 'filler', null), ('novel', 'filler', null), ('novels', 'filler', null),
    ('written', 'filler', null),
    ('în', 'filler', null), ('despre', 'filler', null), ('cu', 'filler', null),
    ('o', 'filler', null), ('un', 'filler', null), ('din', 'filler', null),
    ('de', 'filler', null), ('și', 'filler', null), ('poveste', 'filler', null),
    ('povești', 'filler', null), ('carte', 'filler', null), ('cărți', 'filler', null),
    ('scrisă', 'filler', null), ('scrise', 'filler', null)
  ) as words (phrase, kind, filter_value);
$_$;

create or replace function public.search_tags(term text, page_size integer default 21, page_offset integer default 0)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  wanted_rows integer := least(greatest(coalesce(page_size, 21), 1), 60);
  folded text := public.search_fold(term);
  -- S1-E18-19: one "contains" pattern for each English spelling of the term.
  patterns text[] := public.search_like_patterns(term);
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
      (tags.normalised_name like any (patterns)
        or exists (select 1 from public.tag_names
          where tag_names.tag_id = tags.id and tag_names.normalised_name like any (patterns))) as contains
    from public.tags
    join public.story_tags on story_tags.tag_id = tags.id
    join public.listed_stories('popular', null, null, null, null) as visible on visible.id = story_tags.story_id
    where tags.status = 'approved'
      and (tags.normalised_name like any (patterns)
        or public.search_name_is_close(folded, tags.normalised_name)
        or exists (select 1 from public.tag_names
          where tag_names.tag_id = tags.id
            and (tag_names.normalised_name like any (patterns)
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

create or replace function public.search_spaces(term text, skip integer default 0, how_many integer default 20)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  page_size integer := least(greatest(coalesce(how_many, 20), 1), 50);
  -- S1-E18-19: one pattern for each English spelling of the term.
  patterns text[] := public.search_like_patterns(term);
  found jsonb;
  total integer;
begin
  -- Step 1: a term under 2 letters is too short to mean anything, as for stories (S1-E5-04).
  if char_length(public.search_fold(term)) < 2 then
    return jsonb_build_object('spaces', '[]'::jsonb, 'total', 0, 'has_more', false);
  end if;
  -- Step 2: every live space whose card the caller may see and whose name or description holds
  -- the term, without diacritics; the busiest first, then one page.
  with seen as (
    select spaces as row_data, public.space_latest_activity(spaces) as activity from public.spaces
    where spaces.deleted_at is null and public.space_card_visible(spaces)
      and public.search_fold(spaces.name || ' ' || spaces.description) like any (patterns)
  ), page as (
    select seen.* from seen order by seen.activity desc, (seen.row_data).name
    offset greatest(coalesce(skip, 0), 0) limit page_size
  )
  select coalesce((select jsonb_agg(public.space_json(page.row_data) order by page.activity desc, (page.row_data).name)
                   from page), '[]'::jsonb),
         (select count(*)::integer from seen)
  into found, total;
  -- Step 3: the answer, shaped as space_list()'s.
  return jsonb_build_object('spaces', found, 'total', total,
    'has_more', greatest(coalesce(skip, 0), 0) + page_size < total);
end;
$$;

create or replace function public.tag_for_name(typed_name text, preferred_language text default NULL::text, include_waiting boolean default false)
returns uuid
language sql stable security definer
set search_path = ''
as $$
  -- S1-E18-19: the name as typed, then its American and British spelling ("humour" is "Humor").
  with wanted as (
    select spelled.normalised, spelled.place
    from unnest(public.english_spellings(public.normalise_tag(typed_name)))
      with ordinality as spelled (normalised, place)
  )
  select found.tag_id from (
    -- The tag's own stored form (as first typed, or the seeded English name).
    select tags.id as tag_id, 0 as rank_order, wanted.place as spelling_place
    from public.tags, wanted
    where tags.normalised_name = wanted.normalised
    union all
    -- Its name in any language; the preferred language first.
    select tag_names.tag_id, case when tag_names.language_code = preferred_language then 1 else 2 end, wanted.place
    from public.tag_names, wanted
    where tag_names.normalised_name = wanted.normalised
  ) as found
  join public.tags on tags.id = found.tag_id
  where tags.status = 'approved' or (include_waiting and tags.status = 'waiting')
  order by (tags.status = 'approved') desc, found.spelling_place, found.rank_order
  limit 1;
$$;

create or replace function public.story_list_search_head(list_kind text, list_key text)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  found_category_id uuid;
  found_category_slug text;
  found_tag_id uuid;
  found_tag_name text;
  found_genre_slug text;
  found_genre_name text;
  found_mood_slug text;
  found_mood_name text;
  listed_ids uuid[];
begin
  -- Step 1: find the list; anything else has no head.
  if list_kind = 'category' then
    select categories.id, categories.slug into found_category_id, found_category_slug
    from public.categories where categories.slug = list_key;
    if found_category_id is null then return null; end if;
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.category_id = found_category_id));
  elsif list_kind = 'tag' then
    select tags.id, tags.name into found_tag_id, found_tag_name
    from public.tags
    -- Only an approved tag: a waiting one is seen by its writer alone, a rejected one by nobody
    -- (CMS-1e).
    -- S1-E18-19: an address with the other English spelling finds the tag too; the name in the
    -- answer is the tag's own, so the server forwards "/discover/t/Humour" to it.
    where tags.normalised_name = any (public.english_spellings(public.normalise_tag(list_key)))
      and tags.status = 'approved'
    order by tags.normalised_name = public.normalise_tag(list_key) desc
    limit 1;
    if found_tag_id is null then return null; end if;
    listed_ids := public.searchable_stories_among(array(
      select story_tags.story_id from public.story_tags where story_tags.tag_id = found_tag_id));
  elsif list_kind = 'genre' then
    -- SEO-FIX-6: a genre for every age only. An 18+ genre (Erotica) gets no page of its own for
    -- search engines: visitors and under-18s can't open it, so it would be an empty page.
    select genres.slug, genres.name_ro into found_genre_slug, found_genre_name
    from public.genres
    where genres.slug = list_key and genres.minimum_rating = 'all_ages';
    if found_genre_slug is null then return null; end if;
    -- The GIN index on genre_slugs finds the stories (S1-E3-01).
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.genre_slugs @> array[found_genre_slug]));
  elsif list_kind = 'mood' then
    -- MOODS-3: a mood page, "/discover/m/<mood>", one of the twelve moods (MOODS-1).
    select moods.slug, moods.name_ro into found_mood_slug, found_mood_name
    from public.moods where moods.slug = list_key;
    if found_mood_slug is null then return null; end if;
    -- The GIN index on mood_slugs finds the stories (MOODS-1).
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.mood_slugs @> array[found_mood_slug]));
  else
    return null;
  end if;
  -- Step 2: the count, whether the page may be listed and the newest stories.
  return jsonb_build_object(
    'kind', list_kind,
    'key', coalesce(found_category_slug, found_tag_name, found_genre_slug, found_mood_slug),
    'name', coalesce(found_tag_name, found_genre_name, found_mood_name),
    'story_count', cardinality(listed_ids),
    -- The line staff wrote under the page's title (BOOKS-A06, BOOKS-A09), in Romanian, the
    -- language the app opens in, or English; null when there is none.
    'line', public.list_page_line(list_kind, list_key, 'ro') ->> 'line',
    -- MOODS-3 (Robert, 17 Dec 2026: a page may be listed from one story): a mood page too.
    'is_listed', case when list_kind in ('category', 'mood') then cardinality(listed_ids) >= 1
                      else cardinality(listed_ids) >= public.tag_page_story_minimum() end,
    'stories', coalesce((
      select jsonb_agg(jsonb_build_object('title', newest.title, 'slug', newest.slug)
                       order by newest.first_published_at desc)
      from (
        select stories.title, stories.slug, stories.first_published_at
        from public.stories
        where stories.id = any (listed_ids)
        order by stories.first_published_at desc nulls last
        limit 12
      ) as newest
    ), '[]'::jsonb)
  );
end;
$$;

create or replace function public.topic_ids_of(topic_kind text, topic_key text)
returns table(category_id uuid, tag_id uuid)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  -- Step 1: a genre, by its slug.
  if topic_kind = 'category' then
    return query select categories.id, null::uuid from public.categories where categories.slug = topic_key;
    return;
  end if;
  -- Step 2: a tag, by any look-alike of its name, and only once staff approved it (CMS-1e).
  if topic_kind = 'tag' then
    return query select null::uuid, tags.id from public.tags
      -- S1-E18-19: in either English spelling, the one as typed first.
      where tags.normalised_name = any (public.english_spellings(public.normalise_tag(topic_key)))
        and tags.status = 'approved'
      order by tags.normalised_name = public.normalise_tag(topic_key) desc
      limit 1;
    return;
  end if;
  raise exception 'Only a genre or a tag can be followed.' using errcode = 'invalid_parameter_value';
end;
$$;

/* Step 2: the names of two genres and a mood. The keys stay. */
update public.genres set name_en = 'Cozy mystery' where slug = 'cosy_mystery' and name_en = 'Cosy mystery';
update public.genres set name_en = 'Cozy fantasy' where slug = 'cosy_fantasy' and name_en = 'Cosy fantasy';
update public.moods set name_en = 'Cozy' where slug = 'cosy' and name_en = 'Cosy';

/*
 * Step 3: three tags take their American name. If a tag with the new name exists already, the old
 * one keeps its name, because two tags are joined by staff, never by a migration.
 */
do $$
declare
  renamed record;
begin
  for renamed in
    select tags.id, names.new_name
    from (values ('Humour', 'Humor'), ('Honour', 'Honor'), ('Neighbours', 'Neighbors'))
      as names (old_name, new_name)
    join public.tags on tags.normalised_name = public.normalise_tag(names.old_name)
    where not exists (select 1 from public.tags as taken
                      where taken.normalised_name = public.normalise_tag(names.new_name))
      and not exists (select 1 from public.tag_names as taken
                      where taken.normalised_name = public.normalise_tag(names.new_name)
                        and taken.tag_id <> tags.id)
  loop
    update public.tags
    set name = renamed.new_name, normalised_name = public.normalise_tag(renamed.new_name)
    where tags.id = renamed.id;
    -- The English name staff see and translate from follows; a name staff changed stays.
    update public.tag_names
    set name = renamed.new_name, normalised_name = public.normalise_tag(renamed.new_name)
    where tag_names.tag_id = renamed.id and tag_names.language_code = 'en'
      and tag_names.normalised_name = any (public.english_spellings(public.normalise_tag(renamed.new_name)));
  end loop;
end;
$$;

/* Step 4: the English texts of the public pages. The helpers live only while this file runs. */

/**
 * One English text with American words. An address, a Markdown link's target and a {{placeholder}}
 * stay as they are.
 */
create function pg_temp.american_text(english_text text)
returns text
language plpgsql
as $$
declare
  piece text;
  pair record;
  answer text := '';
begin
  -- Step 1: split into words and the pieces that must not change (odd and even matches together).
  for piece in
    select matched[1] from regexp_matches(english_text,
      '(\]\([^)]*\)|https?://\S+|\{\{[^}]*\}\}|(?:(?!\]\(|https?://|\{\{).)+|.)', 'gs') as matched
  loop
    if piece !~ '^(\]\(|https?://|\{\{)' then
      for pair in
        select british, american from public.english_spelling_pairs()
        union all
        -- Words that change on our pages only: a search for them must stay as typed.
        select words.british, words.american
        from (values ('pupil', 'student'), ('straight away', 'right away'), ('learnt\M', 'learned'),
          ('towards\M', 'toward'), ('tick\M', 'select'), ('realises\M', 'realizes'))
          as words (british, american)
      loop
        piece := regexp_replace(piece, '\m' || pair.british || '(?![dr])', pair.american, 'g');
        piece := regexp_replace(piece, '\m' || initcap(left(pair.british, 1)) || substr(pair.british, 2) || '(?![dr])',
          upper(left(pair.american, 1)) || substr(pair.american, 2), 'g');
      end loop;
    end if;
    answer := answer || piece;
  end loop;
  return answer;
end;
$$;

/**
 * A page's content with American words in its English texts. Romanian texts, addresses, keys and
 * picture names stay.
 */
create function pg_temp.american_content(content jsonb)
returns jsonb
language plpgsql
as $$
declare
  answer jsonb;
begin
  if jsonb_typeof(content) = 'string' then
    return to_jsonb(pg_temp.american_text(content #>> '{}'));
  end if;
  if jsonb_typeof(content) = 'array' then
    select coalesce(jsonb_agg(pg_temp.american_content(item.value) order by item.place), '[]'::jsonb)
    into answer from jsonb_array_elements(content) with ordinality as item (value, place);
    return answer;
  end if;
  if jsonb_typeof(content) = 'object' then
    select coalesce(jsonb_object_agg(field.key,
      case when field.key in ('ro', 'slug', 'href', 'link', 'url', 'address', 'path', 'image', 'picture',
                              'icon', 'tag', 'tags', 'kind', 'type', 'theme', 'section', 'area',
                              'story_slug', 'author')
        then field.value else pg_temp.american_content(field.value) end), '{}'::jsonb)
    into answer from jsonb_each(content) as field;
    return answer;
  end if;
  return content;
end;
$$;

do $$
declare
  page record;
begin
  -- Step 4a: Help, questions, guides and the home page. The version visitors read today and every
  -- one waiting for its day (the guide of 25 December) get a copy with the American words.
  for page in
    select shown.* from (
      select versions.*, row_number() over (
        partition by versions.content_kind, versions.entry_key, versions.market_code,
          greatest(versions.show_from, public.romania_today())
        order by versions.show_from desc, versions.published_at desc) as place
      from public.cms_versions as versions
      where versions.status = 'published' and versions.language_code = 'en'
    ) as shown
    where shown.place = 1 and not shown.is_removal
      and (shown.show_until is null or shown.show_until > public.romania_today())
      and shown.content is distinct from pg_temp.american_content(shown.content)
  loop
    insert into public.cms_versions (content_kind, entry_key, market_code, language_code, content,
      status, show_from, show_until, published_at)
    values (page.content_kind, page.entry_key, page.market_code, page.language_code,
      pg_temp.american_content(page.content), 'published',
      greatest(page.show_from, public.romania_today()), page.show_until, clock_timestamp());
  end loop;

  -- Step 4b: the landing pages, whose versions hold both languages.
  for page in
    select shown.* from (
      select versions.*, row_number() over (
        partition by versions.page_id, greatest(versions.show_from, public.romania_today())
        order by versions.show_from desc, versions.published_at desc) as place
      from public.landing_page_versions as versions
      where versions.status = 'published'
    ) as shown
    where shown.place = 1
      and (shown.take_down_on is null or shown.take_down_on > public.romania_today())
      and shown.content is distinct from pg_temp.american_content(shown.content)
  loop
    insert into public.landing_page_versions (page_id, content, status, show_from, take_down_on,
      published_at)
    values (page.page_id, pg_temp.american_content(page.content), 'published',
      greatest(page.show_from, public.romania_today()), page.take_down_on, clock_timestamp());
  end loop;
end;
$$;

-- Step 4c: a day of the learning path and the ready answers staff send in English.
update public.learning_path_steps set lesson_en = pg_temp.american_text(lesson_en)
where lesson_en is distinct from pg_temp.american_text(lesson_en);
update public.support_canned_replies set body_en = pg_temp.american_text(body_en)
where body_en is distinct from pg_temp.american_text(body_en);

drop function pg_temp.american_content(jsonb);
drop function pg_temp.american_text(text);
