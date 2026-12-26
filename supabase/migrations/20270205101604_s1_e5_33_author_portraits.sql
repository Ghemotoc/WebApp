/*
 * S1-E5-33: portraits of classic writers, and the number of works counted by hand.
 *
 * What it adds:
 * 1. The storage folder `author-portraits`. classic_authors has had a portrait's path, credit and
 *    licence since AUTHOR-1a, and a rule that only a writer who died may have one. The folder
 *    itself was missing. Staff with the Classics area add a file; anyone sees it once a writer's page
 *    uses it. A portrait is no member's upload, so it has no picture check: staff choose it.
 * 2. classic_authors.works_by_hand (Oscar and Charlie, 26 Dec 2026). The website counts the
 *    different titles in the language that has the most, so it misses a writer whose works are
 *    spread over languages: Machiavelli has three works here, but no language has all of them.
 *    Someone who read the list sets the number for such a writer.
 *
 * Flow: the classics loader (fill_classic_author_details()) or staff (admin_update_classic_author())
 * -> classic_authors -> classic_author_page() and refresh_classic_author_totals().
 * Tested in: supabase/tests/database/704-author-portraits.test.sql.
 */

/* ---------- 1. The number of works, counted by hand ---------- */

alter table public.classic_authors add column works_by_hand integer
  constraint classic_authors_works_by_hand_range check (works_by_hand between 3 and 1000);
comment on column public.classic_authors.works_by_hand is
  'How many different works the writer has here, counted by a person, for a writer whose works are spread over languages; null for the count by titles. The higher of the two shows (S1-E5-33).';

/*
 * classic_author_editable_fields(): as in AUTHOR-1a, plus works_by_hand.
 */
create or replace function public.classic_author_editable_fields()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['name', 'slug', 'birth_year', 'pronoun', 'is_collection', 'lede_views', 'hook_views',
    'bio_views', 'fun_fact_views', 'source_links', 'wikidata_id', 'portrait_path', 'portrait_credit',
    'portrait_licence', 'portrait_source_url', 'best_story_id', 'works_by_hand'];
$$;

/*
 * apply_classic_author_changes(): as in AUTHOR-1a, plus works_by_hand.
 */
create or replace function public.apply_classic_author_changes(
  target_author_id uuid, changes jsonb, from_staff boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  before_row public.classic_authors;
  after_row public.classic_authors;
  fields text[];
  wanted jsonb;
begin
  -- Step 1: the author, locked, and only fields that can be set.
  select * into before_row from public.classic_authors
  where classic_authors.id = target_author_id for update;
  if not found then
    raise exception 'No such author.' using errcode = 'no_data_found';
  end if;
  if jsonb_typeof(changes) is distinct from 'object' or exists (
      select 1 from jsonb_object_keys(changes) as field
      where field <> all (public.classic_author_editable_fields())) then
    raise exception 'One of those fields can''t be changed here.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 2: the loader leaves alone every field staff changed.
  fields := array(select field from jsonb_object_keys(changes) as field
                  where from_staff or field <> all (before_row.staff_edited_fields) order by field);
  wanted := (select coalesce(jsonb_object_agg(field, changes -> field), '{}'::jsonb)
             from unnest(fields) as field);
  -- Step 3: tidy the name like admin_add_classic_author() does; check the address and the pick.
  if wanted ? 'name' then
    wanted := jsonb_set(wanted, '{name}', to_jsonb(public.normalise_romanian_letters(
      regexp_replace(btrim(coalesce(wanted ->> 'name', '')), '\s+', ' ', 'g'))));
  end if;
  if wanted ? 'slug' and public.classic_author_slug_taken(wanted ->> 'slug', target_author_id) then
    raise exception 'Another author uses that address.' using errcode = 'check_violation', hint = 'slug_taken';
  end if;
  if wanted ->> 'best_story_id' is not null and not exists (
      select 1 from public.stories
      where stories.id = (wanted ->> 'best_story_id')::uuid and stories.classic_author_id = target_author_id
        and stories.deleted_at is null) then
    raise exception 'That work isn''t by this author.' using errcode = 'check_violation', hint = 'not_this_author';
  end if;
  -- Step 4: the new values over the old ones; the table's checks refuse anything out of shape.
  after_row := jsonb_populate_record(before_row, wanted);
  update public.classic_authors set
    name = after_row.name, slug = after_row.slug, birth_year = after_row.birth_year,
    pronoun = after_row.pronoun, is_collection = after_row.is_collection,
    lede_views = coalesce(after_row.lede_views, '{}'::jsonb),
    hook_views = coalesce(after_row.hook_views, '{}'::jsonb),
    bio_views = coalesce(after_row.bio_views, '{}'::jsonb),
    fun_fact_views = coalesce(after_row.fun_fact_views, '{}'::jsonb),
    source_links = coalesce(after_row.source_links, '[]'::jsonb),
    wikidata_id = after_row.wikidata_id, portrait_path = after_row.portrait_path,
    portrait_credit = after_row.portrait_credit, portrait_licence = after_row.portrait_licence,
    portrait_source_url = after_row.portrait_source_url, best_story_id = after_row.best_story_id,
    works_by_hand = after_row.works_by_hand,
    staff_edited_fields = case when from_staff
      then array(select distinct field from unnest(before_row.staff_edited_fields || fields) as field order by field)
      else before_row.staff_edited_fields end
  where classic_authors.id = target_author_id
  returning * into after_row;
  -- Step 5: what changed, for the audit log and the caller.
  return jsonb_build_object('fields', to_jsonb(fields),
    'before', (select coalesce(jsonb_object_agg(field, to_jsonb(before_row) -> field), '{}'::jsonb) from unnest(fields) as field),
    'after', (select coalesce(jsonb_object_agg(field, to_jsonb(after_row) -> field), '{}'::jsonb) from unnest(fields) as field));
end;
$$;

/*
 * classic_author_shows_every_book(): may this reader open every book of a classic writer?
 *
 * Inputs: the writer. Returns: false when a book is hidden in the reader's country or rated above
 * the reader's age (rule 18). Errors: none. Flow: classic_author_page() only.
 */
create function public.classic_author_shows_every_book(target_author_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not exists (
    select 1 from public.stories
    where stories.classic_author_id = target_author_id
      and stories.deleted_at is null and stories.first_published_at is not null
      and (coalesce((select public.viewer_country()), '') = any (stories.hidden_in_countries)
           or not public.rating_allows(stories.rating)));
$$;
comment on function public.classic_author_shows_every_book(uuid) is
  'Internal: whether this reader may open every book of a classic writer, by country and age (S1-E5-33).';
revoke execute on function public.classic_author_shows_every_book(uuid) from public, anon, authenticated;

/*
 * classic_author_total_candidates(): as in S1-E5-17, plus the numbers counted by hand (step 6).
 */
create or replace function public.classic_author_total_candidates()
returns table (author_id uuid, country_code text, lowest_rating public.story_rating,
  shown_count integer, newest_work_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  -- Step 1: every classic on the site with its writer and its title in a comparable form.
  with books as materialized (
    select stories.classic_author_id as author_id, authors.is_collection, entries.language_code,
      public.normalise_tag(stories.title) as title, entries.rating, entries.hidden_in_countries,
      entries.first_published_at
    from public.story_row_entries as entries
    join public.stories on stories.id = entries.story_id
    join public.classic_authors as authors on authors.id = stories.classic_author_id
    where entries.is_classic
  ),
  -- Step 2: the places that need a line: everywhere, and each country where a book is hidden.
  places as (
    select books.author_id, '' as country_code from books
    union
    select books.author_id, hidden.country_code
    from books cross join lateral unnest(books.hidden_in_countries) as hidden (country_code)
  ),
  -- Step 3: each title once per place and language, under the lowest rating it is open at.
  titles as (
    select places.author_id, places.country_code, books.is_collection, books.language_code,
      books.title, min(books.rating) as rating, count(*) as book_count,
      max(books.first_published_at) as newest_work_at
    from places
    join books on books.author_id = places.author_id
      and not (places.country_code = any (books.hidden_in_countries))
    group by places.author_id, places.country_code, books.is_collection, books.language_code, books.title
  ),
  -- Step 4: the titles of a language in rating order, so the one that completes a page is known.
  numbered as (
    select titles.*, row_number() over (
      partition by titles.author_id, titles.country_code, titles.language_code
      order by titles.rating, titles.title) as place_in_language
    from titles
  ),
  -- Step 5: the line of each writer and place.
  counted as (
    select numbered.author_id, numbered.country_code,
      min(numbered.rating) filter (
        where numbered.place_in_language = public.classic_author_page_minimum()
          and not numbered.is_collection) as lowest_rating,
      case when bool_or(numbered.is_collection) then sum(numbered.book_count)
           else max(numbered.place_in_language) end::integer as shown_count,
      max(numbered.newest_work_at) as newest_work_at
    from numbered
    group by numbered.author_id, numbered.country_code
  ),
  -- Step 6 (S1-E5-33): the writers counted by hand, and the highest rating among their books: from
  -- that rating a reader opens every one of them, so the number a person counted is right.
  counted_by_hand as (
    select authors.id as author_id, authors.works_by_hand, max(books.rating) as highest_rating
    from public.classic_authors as authors
    join books on books.author_id = authors.id
    where authors.works_by_hand is not null and not authors.is_collection
    group by authors.id
    having count(*) >= public.classic_author_page_minimum()
  )
  -- Step 7: a country where every book is hidden has a line too, so its readers get no link. The
  -- number by hand is only for places where nothing is hidden, which is the line for everywhere.
  select places.author_id, places.country_code,
    least(counted.lowest_rating, by_hand.highest_rating),
    greatest(coalesce(counted.shown_count, 0), by_hand.works_by_hand), counted.newest_work_at
  from places
  left join counted on counted.author_id = places.author_id and counted.country_code = places.country_code
  left join counted_by_hand as by_hand on by_hand.author_id = places.author_id and places.country_code = '';
$$;

/* ---------- 2. Portraits ---------- */

-- Private: a page asks for a signed address, so a portrait nobody uses any more can't be opened.
-- 1 MB is plenty for a picture that is at most 400 px wide on the page.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('author-portraits', 'author-portraits', false, 1048576, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- One portrait belongs to one writer, and the read rule below finds the writer by the path.
create unique index classic_authors_portrait_path_key on public.classic_authors (portrait_path)
  where portrait_path is not null;
comment on column public.classic_authors.portrait_path is
  'The portrait''s file in the author-portraits bucket ("ion-creanga.webp"); only for a writer who died and never for a collection (AUTHOR-1a, S1-E5-33).';

/*
 * author_portrait_is_shown(): is this file the portrait of a classic writer?
 *
 * Input: a file's name in `author-portraits`; null for a writer without one. Returns: true while a
 * writer who died has it as the portrait. Errors: none.
 * Flow: the policy author_portraits_select_shown and classic_author_page().
 */
create function public.author_portrait_is_shown(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- Robert, 18 Dec 2026, 20:44 UTC: portraits only of writers who died.
  select exists (
    select 1 from public.classic_authors
    where classic_authors.portrait_path = object_name
      and classic_authors.died_year is not null and not classic_authors.is_collection);
$$;
comment on function public.author_portrait_is_shown(text) is
  'True while a classic writer who died has this file as the portrait (S1-E5-33).';
revoke execute on function public.author_portrait_is_shown(text) from public;
grant execute on function public.author_portrait_is_shown(text) to anon, authenticated;

/*
 * author_portrait_upload_allowed(): may the signed-in person add this portrait?
 *
 * Input: the file's name: the writer's address and the ending ("ion-creanga.webp"). A second
 * portrait of the same writer takes a number ("ion-creanga-2.webp"), because a file is never
 * replaced. Returns: true for staff with the Classics area, for a writer who died and is no
 * collection. Errors: none. Flow: the policy author_portraits_insert_classics_staff.
 */
create function public.author_portrait_upload_allowed(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.staff_may('classics', 'act')
    and coalesce(object_name, '') ~ '^[a-z0-9]+(-[a-z0-9]+)*\.(jpe?g|png|webp)$'
    and exists (
      select 1 from public.classic_authors
      where classic_authors.slug in (
          split_part(object_name, '.', 1),
          regexp_replace(split_part(object_name, '.', 1), '-[0-9]+$', ''))
        and classic_authors.died_year is not null and not classic_authors.is_collection);
$$;
comment on function public.author_portrait_upload_allowed(text) is
  'True for staff with the Classics area and a file named after a classic writer who died (S1-E5-33).';
revoke execute on function public.author_portrait_upload_allowed(text) from public, anon;
grant execute on function public.author_portrait_upload_allowed(text) to authenticated;

/*
 * Policy author_portraits_insert_classics_staff: owner and admin (the Classics area) add a portrait
 * of a writer who died. Nobody else adds one, and nobody replaces or deletes a file here: there is
 * no policy for that.
 */
create policy author_portraits_insert_classics_staff
  on storage.objects for insert to authenticated
  with check (bucket_id = 'author-portraits' and public.author_portrait_upload_allowed(name));
comment on policy author_portraits_insert_classics_staff on storage.objects is
  'Allows staff with the Classics area to add a portrait named after a classic writer who died (S1-E5-33).';

/*
 * Policy author_portraits_select_shown: anyone, signed in or not, opens one portrait that a
 * writer's page uses. A file no page uses stays closed, and nobody can list the folder.
 */
create policy author_portraits_select_shown
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'author-portraits' and public.storage_reads_one_file()
    and public.author_portrait_is_shown(name));
comment on policy author_portraits_select_shown on storage.objects is
  'Allows anyone to read one portrait that a classic writer''s page uses (S1-E5-33, STORAGE-1).';

/*
 * Policy author_portraits_select_classics_staff: staff who see the Classics area read every
 * portrait, so they can look at one before a page uses it.
 */
create policy author_portraits_select_classics_staff
  on storage.objects for select to authenticated
  using (bucket_id = 'author-portraits' and (select public.staff_may('classics', 'view')));
comment on policy author_portraits_select_classics_staff on storage.objects is
  'Allows staff with the Classics area to read every portrait, used or not (S1-E5-33).';

/* ---------- 3. The page ---------- */

/*
 * classic_author_page(): as in S1-E5-17, with two changes: the number of works counted by hand, and
 * the portrait by its own rule instead of the picture check of members' uploads.
 */
create or replace function public.classic_author_page(author_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  author public.classic_authors;
  moved_to text;
  shown_ids uuid[];
  works_total integer;
  best_id uuid;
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
  -- Step 3: "Start with": staff's pick when this reader may open it, else the most read work.
  select shown.id into best_id
  from public.stories as shown
  where shown.id = any (shown_ids)
  order by (author.best_story_id in (shown.id, shown.edition_of_story_id)) is true desc,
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
