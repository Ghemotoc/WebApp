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
--   tags                  each tag the work names, added once and approved by the owner account
--                         (a classic's tags are staff-chosen, from vocabulary.txt);
--   story_tags            the work's tags become exactly the listed ones;
--   audit_log             one row per work that changed, so Staff > Audit log shows the run.
-- Classics text must never change (Robert, 30 Nov 2026: word for word as the source), so this file
-- reads and writes no chapter at all; scripts/classics/classic-tags.test.ts fails the build if it
-- ever names that table.
-- Safe to run twice: a work whose genres and tags already match changes nothing and writes no
-- audit row. A work that isn't on the platform (withdrawn, or not loaded yet) is skipped.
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
  -- Step 2: find the work the same way the loader does: by its author's name and its title, the
  -- first edition only. A work that isn't there is skipped, not an error.
  select stories.id into saved_story_id from public.stories
  join public.classic_works on classic_works.story_id = stories.id
  join public.classic_authors on classic_authors.id = stories.classic_author_id
  where classic_authors.name = work ->> 'author' and stories.title = clean_title
    and stories.deleted_at is null and stories.edition_of_story_id is null;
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
  -- Step 5: each tag once in public.tags, approved, so it shows on the story page and in search
  -- (only approved tags are public). A tag staff once rejected stays rejected and is skipped.
  foreach tag_name in array array(select jsonb_array_elements_text(work -> 'tags')) loop
    insert into public.tags (name, normalised_name, status, decided_by_user_id, decided_at, decision_reason)
    values (tag_name, public.normalise_tag(tag_name), 'approved', owner_id, now(),
      'Classics tag list (CLASSICS-TAGS, Robert, 12 Dec 2026)')
    on conflict (normalised_name) do nothing;
    select tags.* into tag_row from public.tags where tags.normalised_name = public.normalise_tag(tag_name);
    if tag_row.status = 'waiting' then
      update public.tags set status = 'approved', decided_by_user_id = owner_id, decided_at = now(),
        decision_reason = 'Classics tag list (CLASSICS-TAGS, Robert, 12 Dec 2026)'
      where tags.id = tag_row.id;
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
  if genres_changed or tags_added > 0 or tags_removed > 0 then
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Genres and tags for every classic (CLASSICS-TAGS, Robert, 12 Dec 2026)',
      jsonb_build_object('genres', to_jsonb(wanted_genres), 'tags', work -> 'tags'));
  end if;
  return format('%s: genres %s, %s tags added, %s removed%s', clean_title,
    case when genres_changed then 'saved' else 'unchanged' end, tags_added, tags_removed,
    case when cardinality(skipped) > 0 then ', skipped rejected ' || array_to_string(skipped, ', ') else '' end);
end;
$tagger$;
