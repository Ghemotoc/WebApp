-- tag-classic.sql: defines pg_temp.tag_classic(work), which gives one loaded classic its genres and
-- tags (CLASSICS-TAGS; Robert, 12 Dec 2026: "add tags to every classic book that we currently have").
-- Who calls it: scripts/classics/build-tags-sql.py writes it at the top of every SQL part, and the
-- "Load classics" GitHub workflow runs those parts when its mode is "tags"
-- (.github/workflows/load-classics.yml). A person may also paste a part into the SQL Editor.
-- What it calls next: nothing outside the tables below; the triggers on stories and story_tags do
-- the rest (an 18+ genre comes off a younger story, tags reach the story's editions, search is
-- reindexed).
--
-- What it changes, and nothing else:
--   stories.genre_slugs   the work's 1 to 3 genres, from content/classics/tags/classic-tags.jsonl;
--   stories.mood_slugs    the work's 0 to 2 moods, worked out from its genres and tags by
--                         content/classics/tags/mood-rules.tsv (CLASSICMOODS-1), on the work and
--                         every language edition of it (MOODS-1: editions are one story); a call
--                         without "moods" leaves them as they are;
--   tags                  each tag the work names, added once and approved by the owner account
--                         (a classic's tags are staff-chosen, from vocabulary.txt), or the tag
--                         already there under the same English or Romanian name (Love, War...);
--   tag_names             each tag's English and Romanian names, so readers see a tag in their
--                         interface language (CMS-1e, Robert, 30 Oct 2026: one tag, a name per
--                         language); a name staff already gave is never replaced;
--   story_tags            the work's tags become exactly the listed ones;
--   audit_log             one row per work that changed, so Staff > Audit log shows the run.
-- Classics text must never change (Robert, 30 Nov 2026: word for word as the source), so this file
-- reads and writes no chapter at all; scripts/classics/classic-tags.test.ts fails the build if it
-- ever names that table.
-- Safe to run twice: a work whose genres and tags already match changes nothing and writes no
-- audit row. A work that isn't on the platform (withdrawn, or not loaded yet) is skipped.

-- pg_temp.classic_tag(tag_key): the tag a vocabulary key stands for ("old age"), found first by its
-- English name in tag_names, then by the stored form in tags. Returns: the tags row, or null.
create or replace function pg_temp.classic_tag(tag_key text) returns public.tags
language sql stable as $finder$
  select tags.* from public.tags
  where tags.id = coalesce(
    (select tag_names.tag_id from public.tag_names
     where tag_names.language_code = 'en' and tag_names.normalised_name = public.normalise_tag(tag_key)),
    (select found.id from public.tags as found where found.normalised_name = public.normalise_tag(tag_key)));
$finder$;

-- pg_temp.name_classic_tags(names): makes sure every vocabulary tag exists, is approved and has its
-- English and Romanian names. Input: {"old age": {"en": "Old age", "ro": "Bătrânețe"}, ...}, written
-- by build-tags-sql.py from vocabulary.txt. Returns: how many names it added (0 on a second run).
-- A tag already on the platform under either name is reused, so "Love" stays one tag; a tag staff
-- rejected stays rejected (tag_classic then skips it); a name another tag holds is left alone.
create or replace function pg_temp.name_classic_tags(names jsonb) returns integer
language plpgsql as $namer$
declare
  owner_id uuid;
  entry record;
  tag_row public.tags;
  added integer := 0;
  added_now integer;
begin
  -- Step 1: the owner account stands in as the staff member who named the tags (as tag_classic).
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if owner_id is null then
    raise exception 'No owner account was found in staff_roles; give your account the owner role first.';
  end if;
  for entry in select key, value ->> 'en' as english, value ->> 'ro' as romanian from jsonb_each(names) loop
    -- Step 2: find the tag by its English name, then by its Romanian name; add it when neither exists.
    tag_row := pg_temp.classic_tag(entry.key);
    if tag_row.id is null then
      select tags.* into tag_row from public.tags
      join public.tag_names on tag_names.tag_id = tags.id
      where tag_names.language_code = 'ro' and tag_names.normalised_name = public.normalise_tag(entry.romanian)
        -- only a tag with no English name yet, so tag_classic can find it by the English one
        and not exists (select 1 from public.tag_names as english
                        where english.tag_id = tags.id and english.language_code = 'en');
    end if;
    if tag_row.status = 'rejected' then
      continue;  -- staff said no to this tag; it gets no names and tag_classic skips it
    elsif tag_row.id is null then
      insert into public.tags (name, normalised_name, status, decided_by_user_id, decided_at, decision_reason)
      values (entry.english, public.normalise_tag(entry.english), 'approved', owner_id, now(),
        'Classics tag list (CLASSICS-TAGS, Robert, 12 Dec 2026)')
      returning * into tag_row;
    elsif tag_row.status = 'waiting' then
      -- Step 3: a writer's waiting tag with the same name is approved, as staff would.
      update public.tags set status = 'approved', decided_by_user_id = owner_id, decided_at = now(),
        decision_reason = 'Classics tag list (CLASSICS-TAGS, Robert, 12 Dec 2026)'
      where tags.id = tag_row.id;
    end if;
    -- Step 4: the names in each open interface language; "do nothing" keeps a name staff gave and
    -- never takes a name another tag already holds in that language.
    insert into public.tag_names (tag_id, language_code, name, normalised_name, named_by_user_id)
    values (tag_row.id, 'en', entry.english, public.normalise_tag(entry.english), owner_id),
           (tag_row.id, 'ro', entry.romanian, public.normalise_tag(entry.romanian), owner_id)
    on conflict do nothing;
    get diagnostics added_now = row_count;
    added := added + added_now;
  end loop;
  return added;
end;
$namer$;

-- pg_temp.find_classic(work, titles): the live classic this work already is, or null.
-- A work is found by its author, title, language and translator (Robert, 19 Dec 2026): by title and
-- author alone, the French Hamlet replaced the text of the English one. "language" must be the
-- story's own. Two codes are one language here: any two of the Chinese family (packs were retagged
-- from zh to lzh after loading), and xx or ron, which no reader can pick and the loader corrects. A translator
-- the pack names must be the story's own, and a story that names none counts only when its
-- source is the work's own (LABELS-1, 23 Dec 2026: the four English Iliads differ only by translator). A work that names no language is found by title
-- and author, as before. "was_author" is the author's name as the pack had it when the
-- work was loaded, so a corrected name doesn't make a second copy. "was_title" is the title as the pack had it
-- before a label was corrected (LABELS-1, Robert, 23 Dec 2026: no translator's name on a cover
-- label); the work is looked for under it first, then under its new title, so the fix renames the
-- book and makes no second copy. "was_translator_name" is a credit an earlier
-- load wrote that the pack now completes ("Andrew Lang" -> "Andrew Lang, Walter Leaf and Ernest Myers"). The same function stands in load-classic.sql, tag-classic.sql and
-- load-classic-atlas.sql, because each runs on its own; classic-finder.test.ts keeps them equal.
create or replace function pg_temp.find_classic(work jsonb, titles text[],
  chinese text[] default array['zh', 'lzh', 'zh-TW', 'zh-HK', 'yue', 'cmn']) returns uuid
language sql stable as $finder$
  select stories.id from public.stories
  join public.classic_authors on classic_authors.id = stories.classic_author_id
  left join public.classic_works on classic_works.story_id = stories.id
  where classic_authors.name in (work ->> 'author', work ->> 'was_author')
    and (stories.title = any (titles) or stories.title in (btrim(work ->> 'was_title'),
         public.normalise_letters_for(btrim(work ->> 'was_title'), work ->> 'language')))
    and stories.deleted_at is null and stories.edition_of_story_id is null
    and (work ->> 'language' is null or stories.language_code = work ->> 'language'
         or stories.language_code in ('xx', 'ron')
         or (stories.language_code = any (chinese) and work ->> 'language' = any (chinese)))
    and (work ->> 'translator_name' is null
         or classic_works.translator_name in (work ->> 'translator_name', work ->> 'was_translator_name')
         or (classic_works.translator_name is null and classic_works.source_url = work ->> 'source_url'))
  order by (stories.title is not distinct from btrim(work ->> 'was_title')
            or stories.title is not distinct from public.normalise_letters_for(btrim(work ->> 'was_title'), work ->> 'language')) desc,
    (classic_authors.name = work ->> 'author') desc, (stories.title = titles[1]) desc,
    (stories.language_code is not distinct from work ->> 'language') desc,
    (classic_works.translator_name is not distinct from work ->> 'translator_name') desc,
    stories.created_at
  limit 1;
$finder$;

create or replace function pg_temp.tag_classic(work jsonb) returns text
language plpgsql as $tagger$
declare
  owner_id uuid;
  classics_id uuid := public.classics_account_id();
  clean_title text := public.normalise_romanian_letters(btrim(work ->> 'title'));
  saved_story_id uuid;
  wanted_genres text[] := array(select jsonb_array_elements_text(work -> 'genres'));
  wanted_tag_ids uuid[] := '{}';
  tag_name text;
  tag_row public.tags;
  skipped text[] := '{}';
  genres_changed boolean := false;
  moods_changed boolean := false;
  tags_added integer := 0;
  tags_removed integer := 0;
begin
  -- Step 1: the owner account stands in as the staff member who chose the tags, as the classics
  -- loader does (load-classic.sql), so the audit log names a real account.
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if owner_id is null then
    raise exception 'No owner account was found in staff_roles; give your account the owner role first.';
  end if;
  -- Step 2: find the work the same way the loader does, the first edition only. A work that isn't
  -- there is skipped, not an error. CLASSICS-ALPHABET: a title keeps its own alphabet's letters (ş in
  -- Turkish); a work loaded before that fix still carries the Romanian ș, so either form finds it.
  saved_story_id := pg_temp.find_classic(work, array[btrim(work ->> 'title'), clean_title]);
  if saved_story_id is null then
    return clean_title || ': not on the platform, skipped';
  end if;
  -- Step 3: every genre must be one of public.genres; a typo stops the part rather than
  -- saving a genre nobody can filter by (the test checks the file first, so this is a backstop).
  if exists (select 1 from unnest(wanted_genres) as wanted (slug)
             where not exists (select 1 from public.genres where genres.slug = wanted.slug)) then
    raise exception '%: a genre in % is not in public.genres', clean_title, wanted_genres;
  end if;
  -- Step 4: save the genres when they differ. The rating trigger drops an 18+ genre from a
  -- younger story (rule 18), so the stored list is read back to compare on the next run.
  update public.stories set genre_slugs = wanted_genres
  where stories.id = saved_story_id and stories.genre_slugs is distinct from wanted_genres;
  genres_changed := found;
  -- Step 4b (CLASSICMOODS-1): the moods the build worked out, on the work and its editions, when
  -- the call carries them and they differ. Every mood must be one of public.moods.
  if work ? 'moods' then
    if exists (select 1 from jsonb_array_elements_text(work -> 'moods') as wanted (slug)
               where not exists (select 1 from public.moods where moods.slug = wanted.slug)) then
      raise exception '%: a mood in % is not in public.moods', clean_title, work -> 'moods';
    end if;
    update public.stories set mood_slugs = array(select jsonb_array_elements_text(work -> 'moods'))
    where (stories.id = saved_story_id or stories.edition_of_story_id = saved_story_id)
      and stories.mood_slugs is distinct from array(select jsonb_array_elements_text(work -> 'moods'));
    moods_changed := found;
  end if;
  -- Step 5: each tag as name_classic_tags left it (approved, with its names). A tag staff once
  -- rejected stays rejected and is skipped; a tag that wasn't prepared stops the part.
  foreach tag_name in array array(select jsonb_array_elements_text(work -> 'tags')) loop
    tag_row := pg_temp.classic_tag(tag_name);
    if tag_row.id is null then
      raise exception '%: the tag "%" was not prepared; run pg_temp.name_classic_tags first', clean_title, tag_name;
    elsif tag_row.status = 'rejected' then
      skipped := skipped || tag_name;
      continue;
    end if;
    wanted_tag_ids := wanted_tag_ids || tag_row.id;
  end loop;
  -- Step 6: the story's tags become exactly the wanted ones: old ones off first (the story keeps
  -- at most ten), then the missing ones on, owned by the classics account like the story.
  delete from public.story_tags
  where story_tags.story_id = saved_story_id and not (story_tags.tag_id = any (wanted_tag_ids));
  get diagnostics tags_removed = row_count;
  insert into public.story_tags (story_id, tag_id, user_id)
  select saved_story_id, wanted.tag_id, classics_id from unnest(wanted_tag_ids) as wanted (tag_id)
  on conflict (story_id, tag_id) do nothing;
  get diagnostics tags_added = row_count;
  -- Step 7: one audit row for a work that changed, with what it now carries.
  if genres_changed or moods_changed or tags_added > 0 or tags_removed > 0 then
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Genres and tags for every classic (CLASSICS-TAGS, Robert, 12 Dec 2026)',
      jsonb_build_object('genres', to_jsonb(wanted_genres), 'moods', work -> 'moods', 'tags', work -> 'tags'));
  end if;
  return format('%s: genres %s, moods %s, %s tags added, %s removed%s', clean_title,
    case when genres_changed then 'saved' else 'unchanged' end,
    case when moods_changed then 'saved' else 'unchanged' end, tags_added, tags_removed,
    case when cardinality(skipped) > 0 then ', skipped rejected ' || array_to_string(skipped, ', ') else '' end);
end;
$tagger$;
