-- load-classic.sql: defines pg_temp.load_classic(work), used by the bulk load of public-domain
-- classics (scripts/classics/build-load-sql.py writes it at the top of every SQL part).
-- Who calls it: the "Load classics" GitHub workflow (.github/workflows/load-classics.yml), or a person
-- pasting a part into the Supabase SQL Editor. What it calls next: the classics helpers built in
-- S1-E11-16 (classic_upsert_story, classic_story_category, check_chapter_text, chapter_publish_now).
--
-- pg_temp.load_classic(work): adds one public-domain work, or more of its chapters, as a classic.
-- Runs as the database owner (the SQL Editor), so it can't use the staff functions, which need a
-- signed-in staff session (require_classics_staff()). It does the same steps they do:
--   admin_save_classic_work -> author, story (classic_upsert_story), classic_works row, audit log;
--   admin_set_classic_chapters -> draft chapters, checked by check_chapter_text(), audit log;
--   admin_publish_classic -> every chapter live through chapter_publish_now(), audit log.
-- Every audit row names the owner account as the person, so Staff › Audit log shows the load.
-- Safe to run twice: a work is found again by its title, author, language and translator
-- (pg_temp.find_classic below), and a chapter by its number.
-- A second run also repairs (book-by-book check, 27 Nov 2026): a chapter already loaded whose text
-- or title differs from the pack gets the pack's version (live at once, kept in its versions), a
-- changed blurb or form is saved, and chapters past the work's new last one are removed. Each repair is in
-- the audit log; a run with nothing to repair changes nothing.
-- A chapter's "kind" (CHAPTER-KINDS: prologue, epilogue, …) is set, or corrected on a second run.
-- A collection we only partly have also lists its missing parts (missing_parts; B21, B22).
-- Followers are not told (tell_followers false), so the load sends no notifications.
-- Sources (Robert, 12 Dec 2026: no classic may say "Source to be added"): a story found with no
-- classic_works row gets one from the pack, and a row with an empty source takes the pack's source;
-- a source staff already saved is never overwritten. A work with "details_only": true only has its
-- details saved this way: it is never created and its chapters are left as they are.
-- A work with "delete": "<reason>", "address", "copy_chapters" and "keep": {address, title, author,
-- chapters} is a second copy of a book (Robert, 19 Dec 2026; by address since 24 Dec 2026). It is
-- deleted only when its address holds exactly that book with that many live chapters and the kept
-- address holds the kept book, live with exactly its chapters; if not, the loader answers "NOT deleted"
-- and changes nothing. The story leaves the site at once and the nightly purge erases it for good.
-- A work with "cover_colour" (one of the twelve new-look keys, such as "ink" for scripture) gives
-- its Label cover that colour instead of the one from its ID (CLASSIC-COLOUR-1), also on a
-- details_only re-run.
-- A work with "context_note": "extremist_historical" (and "context_note_views", its per-work line
-- per interface language) loads as a historical document, rated Adult, behind its gate; a work
-- with "mature_content" gets the mature flag (HISTDOC-1, MATURE-1), also on a details_only re-run.
-- A work with "labels_only": true (LABELS-1; Robert, 23 Dec 2026: no translator on a cover label)
-- only corrects a loaded book's title and author, found under "was_title" and "was_author", and fills
-- an empty translator credit; it never creates a book and leaves its blurb, form, text and slug alone.
-- pg_temp.repair_classic_chapter(saved, new_title, new_body, owner): gives a loaded classic chapter
-- the pack's text and title. A live chapter changes at once and keeps the earlier text among its
-- versions (chapter_revisions), the way admin_fix_classic_typo() does; a draft changes in place.
-- Called by pg_temp.load_classic() below; the caller writes the audit row for the whole work.
create or replace function pg_temp.repair_classic_chapter(saved public.chapters, new_title text,
  new_body text, owner_id uuid) returns void
language plpgsql as $repair$
begin
  -- Step 1: the draft always takes the new text.
  update public.chapters set draft_title = new_title, draft_body = new_body, word_count = public.count_words(new_body)
  where chapters.id = saved.id;
  -- Step 2: a live chapter shows it straight away, and its versions keep it.
  if saved.status = 'published' then
    update public.chapters set published_title = new_title, published_body = new_body,
      published_word_count = public.count_words(new_body)
    where chapters.id = saved.id;
    insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body)
    values (saved.id, saved.user_id, owner_id, 'edited', new_title, new_body);
  end if;
end;
$repair$;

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
-- pg_temp.same_source(a, b): false only when both sources are given and differ once the scheme,
-- "www.", a trailing slash and letter case are set aside (Step 3l, 23 Dec 2026). Null when one is empty.
create or replace function pg_temp.same_source(a text, b text) returns boolean
language sql immutable as $same$
  select case when nullif(btrim(coalesce(a, '')), '') is null or nullif(btrim(coalesce(b, '')), '') is null then null
    else regexp_replace(regexp_replace(lower(btrim(a)), '^https?://(www\.)?', ''), '/+$', '')
       = regexp_replace(regexp_replace(lower(btrim(b)), '^https?://(www\.)?', ''), '/+$', '') end;
$same$;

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

-- Called by pg_temp.load_classic() below (Step 3b, and a "flags_only" row): the countries where a
-- work stays hidden. Returns true when it changed them.
create or replace function pg_temp.save_classic_countries(target_story_id uuid, work jsonb, owner_id uuid)
  returns boolean
language plpgsql as $countries$
declare
  classics_id uuid := public.classics_account_id();
begin
  if work ? 'hidden_in_countries' and exists (select 1 from public.stories where stories.id = target_story_id
       and stories.hidden_in_countries is distinct from
           array(select jsonb_array_elements_text(work -> 'hidden_in_countries'))) then
    update public.stories
    set hidden_in_countries = array(select jsonb_array_elements_text(work -> 'hidden_in_countries'))
    where stories.id = target_story_id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', target_story_id::text, classics_id,
      'Hidden where still under copyright (Robert, 27 Nov 2026)',
      jsonb_build_object('hidden_in_countries', work -> 'hidden_in_countries'));
    return true;
  end if;
  return false;
end;
$countries$;

-- Called by pg_temp.load_classic() below (Step 3g, and a "flags_only" row): saves a work's
-- historical-document note, its views line and the mature flag. Returns true when it changed them.
create or replace function pg_temp.save_classic_flags(target_story_id uuid, work jsonb, owner_id uuid)
  returns boolean
language plpgsql as $flags$
declare
  classics_id uuid := public.classics_account_id();
begin
  if not (work ? 'context_note' or work ? 'context_note_views' or work ? 'mature_content') then
    return false;
  end if;
  if exists (select 1 from public.stories where stories.id = target_story_id
       and (stories.context_note, stories.context_note_views, stories.mature_content, stories.rating)
           is distinct from (
             case when work ? 'context_note' then nullif(btrim(coalesce(work ->> 'context_note', '')), '')
                  else stories.context_note end,
             coalesce(work -> 'context_note_views', stories.context_note_views),
             coalesce((work ->> 'mature_content')::boolean, stories.mature_content),
             case when nullif(btrim(coalesce(work ->> 'context_note', '')), '') is not null
                  then '18_plus'::public.story_rating else stories.rating end)) then
    update public.stories
    set rating = case when nullif(btrim(coalesce(work ->> 'context_note', '')), '') is not null
                      then '18_plus'::public.story_rating else stories.rating end,
        context_note = case when work ? 'context_note'
                            then nullif(btrim(coalesce(work ->> 'context_note', '')), '')
                            else stories.context_note end,
        context_note_views = coalesce(work -> 'context_note_views', stories.context_note_views),
        mature_content = coalesce((work ->> 'mature_content')::boolean, stories.mature_content)
    where stories.id = target_story_id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', target_story_id::text, classics_id,
      'Historical document or mature flag from the pack (Robert, 18 Dec 2026)',
      jsonb_build_object('context_note', work -> 'context_note', 'context_note_views', work -> 'context_note_views',
        'mature_content', work -> 'mature_content'));
    return true;
  end if;
  return false;
end;
$flags$;

-- pg_temp.save_classic_reasons(story_id, work, owner_id): the pack's "rating_reasons" (S1-E5-22,
-- 23 Dec 2026), such as ["dark_themes"] for a historical document, so the site's own default
-- (an 18+ story with no reason gets sexual_content, SPONSORS-f) doesn't apply. Only names on the
-- database's own list (public.story_rating_reason) are taken; any other stops the part. A reason
-- staff chose is never replaced: only an empty list, or sexual_content alone (the default), is.
-- The site's trigger still empties the list of a story rated below 16+. Without the field nothing
-- changes. Called on a first load (after the story and its rating are saved, in the same
-- transaction, so no reader sees the default), on a details_only re-run and on a flags_only row.
-- Returns true when it changed the list.
create or replace function pg_temp.save_classic_reasons(target_story_id uuid, work jsonb, owner_id uuid)
  returns boolean
language plpgsql as $reasons$
declare
  -- text[], not the enum, so this file still loads on a database without SPONSORS-f.
  wanted text[];
  before text[];
  unknown text;
begin
  if not work ? 'rating_reasons' then
    return false;
  end if;
  if jsonb_typeof(work -> 'rating_reasons') <> 'array' then
    raise exception 'rating_reasons must be a list (%)', work ->> 'id';
  end if;
  select reason into unknown from jsonb_array_elements_text(work -> 'rating_reasons') as reason
  where reason not in (select unnest(enum_range(null::public.story_rating_reason))::text) limit 1;
  if unknown is not null then
    raise exception 'rating_reasons: "%" is not on the database''s list (%)', unknown, work ->> 'id';
  end if;
  select coalesce(array_agg(distinct reason order by reason), '{}')
  into wanted from jsonb_array_elements_text(work -> 'rating_reasons') as reason;
  select stories.rating_reasons::text[] into before from public.stories where stories.id = target_story_id;
  if cardinality(wanted) = 0 or before = wanted
     or not (cardinality(before) = 0 or before = array['sexual_content']) then
    return false;
  end if;
  update public.stories set rating_reasons = wanted::public.story_rating_reason[]
  where stories.id = target_story_id and stories.rating in ('16_plus', '18_plus');
  if not found then
    return false;
  end if;
  insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
  values (owner_id, 'classics.work_saved', 'stories', target_story_id::text, public.classics_account_id(),
    'Rating reasons from the pack (S1-E5-22, 23 Dec 2026)',
    jsonb_build_object('rating_reasons', to_jsonb(before)), jsonb_build_object('rating_reasons', to_jsonb(wanted)));
  return true;
end;
$reasons$;

-- pg_temp.fill_translator(story_id, work, owner_id): gives a loaded classic the pack's translator
-- credit where it has none (LABELS-1; Robert, 23 Dec 2026: the translator goes in the credit, never
-- on the cover label). Only empty fields are filled, and only while the story names no translator or
-- the pack's own, so a credit staff saved is never overwritten (a credit an earlier load wrote,
-- named in "was_translator_name", is completed). Returns true when it filled one.
-- Called by pg_temp.load_classic() below, on every run and on a labels_only or details_only one.
create or replace function pg_temp.fill_translator(target_story_id uuid, work jsonb, owner_id uuid)
  returns boolean
language plpgsql as $fill$
declare
  filled integer;
begin
  if nullif(btrim(coalesce(work ->> 'translator_name', '')), '') is null then
    return false;
  end if;
  -- A credit an earlier load wrote ("was_translator_name", still exactly that value) is replaced
  -- with the completed one and its year of death; any other saved credit is only filled in.
  update public.classic_works
  set translator_name = coalesce(nullif(classic_works.translator_name, work ->> 'was_translator_name'),
      work ->> 'translator_name'),
    translator_died_year = case when classic_works.translator_name = work ->> 'was_translator_name'
      then coalesce((work ->> 'translator_died_year')::integer, classic_works.translator_died_year)
      else coalesce(classic_works.translator_died_year, (work ->> 'translator_died_year')::integer) end,
    translation_rights = coalesce(classic_works.translation_rights, work ->> 'translation_rights')
  where classic_works.story_id = target_story_id and work ->> 'translator_name' is not null
    and (classic_works.translator_name is null
         or classic_works.translator_name in (work ->> 'translator_name', work ->> 'was_translator_name'))
    and (classic_works.translator_name is null
         or (classic_works.translator_name = work ->> 'was_translator_name'
             and work ->> 'was_translator_name' is distinct from work ->> 'translator_name')
         or (classic_works.translator_died_year is null and work ->> 'translator_died_year' is not null)
         or (classic_works.translation_rights is null and work ->> 'translation_rights' is not null));
  get diagnostics filled = row_count;
  if filled > 0 then
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', target_story_id::text, public.classics_account_id(),
      'Translator credit added from the pack (Robert, 23 Dec 2026)', public.classic_work_json(target_story_id));
  end if;
  return filled > 0;
end;
$fill$;

create or replace function pg_temp.load_classic(work jsonb) returns text
language plpgsql as $loader$
declare
  owner_id uuid;
  classics_id uuid := public.classics_account_id();
  author_id uuid;
  saved_story_id uuid;
  live_source text;
  own_story_id uuid;
  from_story_id uuid;
  from_source text;
  -- CLASSICS-ALPHABET (Robert, 12 Dec 2026): the ş/ţ swap only for Romanian; other alphabets keep
  -- their own letters, so the text stays a word-for-word copy of its source.
  clean_title text := public.normalise_letters_for(btrim(work ->> 'title'), work ->> 'language');
  -- The title as loads before CLASSICS-ALPHABET stored it, so those works are found and corrected.
  old_title text := public.normalise_romanian_letters(btrim(work ->> 'title'));
  chapter jsonb;
  clean_body text;
  added integer := 0;
  total integer := (work ->> 'chapter_total')::integer;
  details jsonb;
  details_category uuid;
  live_chapter public.chapters;
  published integer := 0;
  saved_chapter public.chapters;
  clean_chapter_title text;
  repaired integer := 0;
  removed integer := 0;
  matches integer;
  live_count integer;
  republish_from timestamptz;
  patch_entry jsonb;
  patch_change jsonb;
  patched_body text;
  patch_todo jsonb;
  patch_language text;
  patch_no_revision boolean;
  move_from integer;
  move_live integer;
  move_first integer;
  move_check boolean;
  move_found boolean;
  patch_line_ends boolean;
  patch_quotes_checked boolean;
  patch_skipped text;
  patch_after text;
begin
  -- Step 1: the owner account stands in as the staff member who adds the work.
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if owner_id is null then
    raise exception 'No owner account was found in staff_roles; give your account the owner role first.';
  end if;
  -- Step 1b: a work marked "withdraw" is taken down instead of loaded: a live book that no
  -- source holds whole (Robert, 30 Nov 2026: a book that can't be fixed is removed entirely).
  -- Its chapters go back to drafts, as admin_unpublish_classic() does, so staff can publish it
  -- again from Staff > Classics; nothing is deleted. A work not loaded yet is skipped.
  if work ? 'withdraw' then
    saved_story_id := pg_temp.find_classic(work, array[clean_title, old_title]);
    if saved_story_id is null then
      return clean_title || ': not loaded, nothing to withdraw';
    end if;
    update public.chapters set status = 'draft', unpublished_at = now()
    where chapters.story_id = saved_story_id and chapters.status = 'published' and chapters.deleted_at is null;
    get diagnostics removed = row_count;
    if removed > 0 then
      insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason)
      values (owner_id, 'classics.unpublished', 'stories', saved_story_id::text, classics_id,
        'Withdrawn after the book-by-book check: ' || (work ->> 'withdraw'));
    end if;
    return clean_title || ': withdrawn (' || removed || ' chapters unpublished)';
  end if;
  -- Step 1b3: a work marked "patch" repairs single characters in its live chapters without any text in
  -- the pack (coordinator, 1 Jan 2027). Each entry names a chapter by position, the md5 of its published
  -- text now, the changes (character position counted from 0 in that text, old characters, new
  -- characters; at most 30 characters each, build-load-sql.py checks it too) and the md5 after. Every
  -- chapter is checked before any is changed: a chapter already at its "after" md5 is skipped, one at
  -- its "before" md5 is patched, anything else (another md5, old characters that differ, an "after"
  -- md5 that doesn't come out) refuses the whole book and stops the part. Only the published text
  -- changes, and the draft when it is the same text; codes, order, titles, rating, countries and dates
  -- stay. The text before is the stored text (Romanian ş ţ already as ș ț). The word counts are set and a revision written as a normal repair does (repair_classic_chapter);
  -- the search text follows through the chapters' own trigger. One audit row per book.
  -- "no_revision": true (Quinn, 1 Jan 2027) keeps no revision, and is allowed only for a change that moves
  -- the backslash of a numbered line behind its digits: old is "\" and digits, new the same digits and
  -- "\", and the character after it in the text is "." or ")". Any other change refuses the whole book.
  -- The audit row says that no revision was kept.
  -- "no_revision": "line_ends" (Quinn, 1 Jan 2027) is the second kind allowed without a revision: a line end
  -- inside a prose paragraph becomes a space. Old is exactly two spaces and a new line, new is one space; the
  -- character before and the one after are neither a space nor a new line; the line after doesn't begin with a
  -- list, heading, quote or picture mark; and the book isn't in a language written without spaces. Anything else
  -- refuses the whole book. A chapter with a reader's comment on chosen words (quote_start_offset) is skipped,
  -- since its offsets count the old lines: the answer names the book and the chapter number, never the comment.
  if work ? 'patch' then
    if (work ->> 'no_revision') is not null and (work ->> 'no_revision') not in ('true', 'line_ends') then
      raise exception 'patch refused: no_revision is true or "line_ends", not %', work ->> 'no_revision';
    end if;
    patch_line_ends := (work ->> 'no_revision') is not distinct from 'line_ends';
    patch_no_revision := coalesce((work ->> 'no_revision') in ('true', 'line_ends'), false);
    patch_skipped := '';
    patch_quotes_checked := exists (select 1 from pg_attribute where attrelid = 'public.comments'::regclass
      and attname = 'quote_start_offset' and not attisdropped);
    saved_story_id := pg_temp.find_classic(work, array[clean_title, old_title]);
    if saved_story_id is null then
      raise exception 'patch refused: % is not loaded', clean_title;
    end if;
    select stories.language_code into patch_language from public.stories where stories.id = saved_story_id;
    if patch_line_ends and split_part(coalesce(patch_language, ''), '-', 1) in ('zh', 'ja', 'th', 'lo', 'km', 'my') then
      raise exception 'patch refused: % is written without spaces, its line ends stay', clean_title;
    end if;
    patch_todo := '[]'::jsonb;
    for patch_entry in select * from jsonb_array_elements(work -> 'patch') loop
      select chapters.* into saved_chapter from public.chapters where chapters.story_id = saved_story_id
        and chapters.position = (patch_entry ->> 'position')::integer and chapters.deleted_at is null;
      if saved_chapter.id is null or saved_chapter.status <> 'published' or saved_chapter.published_body is null then
        raise exception 'patch refused: % has no live chapter %', clean_title, patch_entry ->> 'position';
      end if;
      continue when md5(saved_chapter.published_body) = patch_entry ->> 'after_md5';
      if patch_line_ends and patch_quotes_checked then
        execute 'select exists (select 1 from public.comments where comments.chapter_id = $1 and comments.quote_start_offset is not null)'
          into patch_after using saved_chapter.id;
        if patch_after = 'true' then
          raise notice '%: chapter % skipped', clean_title, patch_entry ->> 'position';
          patch_skipped := patch_skipped || ' ' || (patch_entry ->> 'position');
          continue;
        end if;
      end if;
      if md5(saved_chapter.published_body) is distinct from patch_entry ->> 'before_md5' then
        raise exception 'patch refused: chapter % of % is not the text the patch was made for', patch_entry ->> 'position', clean_title;
      end if;
      patched_body := saved_chapter.published_body;
      for patch_change in select listed.value from jsonb_array_elements(patch_entry -> 'changes') as listed(value)
        order by (listed.value ->> 0)::integer desc loop
        if char_length(patch_change ->> 1) > 30 or char_length(patch_change ->> 2) > 30 then
          raise exception 'patch refused: a change in chapter % of % is longer than 30 characters', patch_entry ->> 'position', clean_title;
        end if;
        if substr(patched_body, (patch_change ->> 0)::integer + 1, char_length(patch_change ->> 1)) is distinct from patch_change ->> 1 then
          raise exception 'patch refused: chapter % of % does not hold the old characters at %', patch_entry ->> 'position', clean_title, patch_change ->> 0;
        end if;
        if patch_no_revision and not patch_line_ends and ((patch_change ->> 1) !~ '^\\[0-9]+$'
            or (patch_change ->> 2) is distinct from substr(patch_change ->> 1, 2) || '\'
            or substr(patched_body, (patch_change ->> 0)::integer + 1 + char_length(patch_change ->> 1), 1) not in ('.', ')')) then
          raise exception 'patch refused: a change in chapter % of % is not a numbered line for a patch without revision', patch_entry ->> 'position', clean_title;
        end if;
        if patch_line_ends then
          -- Only the next 40 signs are read (Quinn, 1 Jan 2027): the rule is the one in dec-load/line_ends.py.
          patch_after := substr(patched_body, (patch_change ->> 0)::integer + 4, 40);
          if (patch_change ->> 1) is distinct from E'  \n' or (patch_change ->> 2) is distinct from ' '
              or (patch_change ->> 0)::integer < 1
              or substr(patched_body, (patch_change ->> 0)::integer, 1) in (' ', E'\n', E'\t', '', '-', U&'\2010', U&'\2011', U&'\2013', U&'\2014', U&'\00AD')
              or left(patch_after, 1) in (' ', E'\n', E'\t', '')
              or patch_after ~ '^([-*+][ \t]|[0-9]+\\?[.)]|\\|#|>|!\[|\||([-*_=][ \t]*){3,}(\n|$))' then
            raise exception 'patch refused: a change in chapter % of % is not a line end inside a paragraph', patch_entry ->> 'position', clean_title;
          end if;
        end if;
        patched_body := overlay(patched_body placing (patch_change ->> 2) from (patch_change ->> 0)::integer + 1
                                for char_length(patch_change ->> 1));
      end loop;
      -- The same gate every loaded chapter passes (length, no HTML, safe links, Romanian letters), in
      -- the saved story's language, not the pack row's.
      patched_body := public.check_chapter_text_for_language(patched_body, patch_language);
      if md5(patched_body) is distinct from patch_entry ->> 'after_md5' then
        raise exception 'patch refused: chapter % of % does not come out as the patch says', patch_entry ->> 'position', clean_title;
      end if;
      patch_todo := patch_todo || jsonb_build_array(jsonb_build_object('id', saved_chapter.id, 'body', patched_body));
    end loop;
    if jsonb_array_length(patch_todo) = 0 then
      return clean_title || ': patch already right'
        || case when patch_skipped <> '' then '; chapter' || case when patch_skipped ~ ' .* ' then 's' else '' end || patch_skipped || ' skipped' else '' end;
    end if;
    for patch_entry in select * from jsonb_array_elements(patch_todo) loop
      select chapters.* into saved_chapter from public.chapters where chapters.id = (patch_entry ->> 'id')::uuid;
      update public.chapters set draft_body = patch_entry ->> 'body', word_count = public.count_words(patch_entry ->> 'body')
      where chapters.id = saved_chapter.id and chapters.draft_body is not distinct from saved_chapter.published_body;
      update public.chapters set published_body = patch_entry ->> 'body',
        published_word_count = public.count_words(patch_entry ->> 'body')
      where chapters.id = saved_chapter.id;
      if not patch_no_revision then
        insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body)
        values (saved_chapter.id, saved_chapter.user_id, owner_id, 'edited', saved_chapter.published_title, patch_entry ->> 'body');
      end if;
    end loop;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.text_set', 'stories', saved_story_id::text, classics_id,
      case when patch_line_ends then 'Line ends inside paragraphs joined from the pack, no revision kept'
        when patch_no_revision then 'Numbered lines repaired from the pack, no revision kept'
        else 'Characters repaired from the pack' end,
      jsonb_build_object('chapters_patched', jsonb_array_length(patch_todo), 'revision_kept', not patch_no_revision,
        'chapters_skipped', nullif(btrim(patch_skipped), '')));
    return clean_title || ': patched (' || jsonb_array_length(patch_todo) || ' chapters)'
      || case when patch_skipped <> '' then '; chapter' || case when patch_skipped ~ ' .* ' then 's' else '' end || patch_skipped || ' skipped' else '' end;
  end if;
  -- Step 1b2: a work marked "republish" undoes exactly one withdraw (Step 1b above; coordinator,
  -- 1 Jan 2027). It carries only the fields that find the work and no text. It refuses, and stops the
  -- part, unless the book is Adult with the mature flag and a country list at that moment, the
  -- withdraw's audit row exists, and every chapter is a draft that the withdraw itself stamped (its
  -- unpublished_at is the audit row's moment, the same transaction's now()) and was live before
  -- (it keeps its published text and first publish date). Those chapters go live again as they were:
  -- same codes, order, words and dates, no revision, no job, no new chapter. A second run answers
  -- that the book is already live.
  if work ? 'republish' then
    saved_story_id := pg_temp.find_classic(work, array[clean_title, old_title]);
    if saved_story_id is null then
      raise exception 'republish refused: % is not loaded', clean_title;
    end if;
    if not exists (select 1 from public.chapters where chapters.story_id = saved_story_id
                   and chapters.deleted_at is null and chapters.status <> 'published')
       and exists (select 1 from public.chapters where chapters.story_id = saved_story_id
                   and chapters.deleted_at is null) then
      return clean_title || ': already live';
    end if;
    if not exists (select 1 from public.stories where stories.id = saved_story_id and stories.rating = '18_plus'
                   and stories.mature_content and cardinality(stories.hidden_in_countries) > 0) then
      raise exception 'republish refused: % is not Adult with the mature flag and a country list', clean_title;
    end if;
    select audit_log.created_at into republish_from from public.audit_log
    where audit_log.action = 'classics.unpublished' and audit_log.target_id = saved_story_id::text
    order by audit_log.created_at desc limit 1;
    if republish_from is null then
      raise exception 'republish refused: % has no withdraw to undo', clean_title;
    end if;
    if exists (select 1 from public.chapters where chapters.story_id = saved_story_id and chapters.deleted_at is null
               and (chapters.status <> 'draft' or chapters.unpublished_at is distinct from republish_from
                    or chapters.published_body is null or chapters.first_published_at is null)) then
      raise exception 'republish refused: not every chapter of % is a draft from that withdraw', clean_title;
    end if;
    update public.chapters set status = 'published', unpublished_at = null
    where chapters.story_id = saved_story_id and chapters.deleted_at is null and chapters.status = 'draft'
      and chapters.unpublished_at = republish_from and chapters.published_body is not null
      and chapters.first_published_at is not null;
    get diagnostics removed = row_count;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.republished', 'stories', saved_story_id::text, classics_id,
      'Withdraw undone', jsonb_build_object('chapters', removed, 'withdrawn_at', republish_from));
    return clean_title || ': republished (' || removed || ' chapters live again)';
  end if;
  -- Step 1c: a work marked "delete" is a second copy of a classic (Robert, 19 Dec 2026: one full
  -- entry stays, the other is deleted, not hidden). "keep" names the entry that stays: its title,
  -- author and number of chapters. The copy goes only when that entry is another story with every
  -- chapter live; otherwise it stays and the answer says why. It is deleted the way delete_my_story()
  -- does it: gone for every reader at once, then erased for good by the nightly purge_deleted_stories()
  -- after content_purge_days, with its saves and comments. Its classic_works row goes now, because
  -- that row has no "on delete cascade" and would make the nightly purge fail.
  -- DELETE-BY-ADDRESS (the coordinator, 24 Dec 2026): a title is not enough to find the copy, since
  -- two pages can share one. Every delete row names the copy's address ("address") with its title,
  -- author and language, and, for a second copy, its live chapters ("copy_chapters") and the page
  -- that stays by address ("keep": {address, title, author, chapters}). Each must match exactly one
  -- live classic; zero or two matches, or any count that differs, answers "NOT deleted".
  if work ? 'delete' then
    if nullif(btrim(coalesce(work ->> 'address', '')), '') is null then
      return clean_title || ': NOT deleted, the row names no address';
    end if;
    if exists (select 1 from public.stories where stories.slug = work ->> 'address' and stories.deleted_at is not null)
       and not exists (select 1 from public.stories where stories.slug = work ->> 'address' and stories.deleted_at is null) then
      return clean_title || ': already deleted';
    end if;
    select count(*) into matches from public.stories
    join public.classic_works on classic_works.story_id = stories.id
    join public.classic_authors on classic_authors.id = stories.classic_author_id
    where stories.slug = work ->> 'address' and stories.deleted_at is null and stories.edition_of_story_id is null
      and stories.title in (clean_title, old_title) and classic_authors.name = work ->> 'author'
      and (stories.language_code = work ->> 'language'
           or (stories.language_code in ('zh', 'lzh') and work ->> 'language' in ('zh', 'lzh')));
    if matches <> 1 then
      return clean_title || ': NOT deleted, ' || matches || ' pages match its address, title, author and language';
    end if;
    select stories.id into saved_story_id from public.stories
    join public.classic_works on classic_works.story_id = stories.id
    join public.classic_authors on classic_authors.id = stories.classic_author_id
    where stories.slug = work ->> 'address' and stories.deleted_at is null and stories.edition_of_story_id is null
      and stories.title in (clean_title, old_title) and classic_authors.name = work ->> 'author'
      and (stories.language_code = work ->> 'language'
           or (stories.language_code in ('zh', 'lzh') and work ->> 'language' in ('zh', 'lzh')));
    select count(*) into live_count from public.chapters
    where chapters.story_id = saved_story_id and chapters.status = 'published' and chapters.deleted_at is null;
    -- "hidden": true is the other case (Robert, 19 Dec 2026, 13:26 UTC): an incomplete book that was
    -- withdrawn and has no full source. There is no copy to keep, so it goes only while no chapter is live.
    if coalesce((work ->> 'hidden')::boolean, false) then
      if live_count > 0 then
        return clean_title || ': NOT deleted, it is live';
      end if;
    else
      if (work ->> 'copy_chapters') is null or live_count <> (work ->> 'copy_chapters')::integer then
        return clean_title || ': NOT deleted, it has ' || live_count || ' live chapters, not ' || coalesce(work ->> 'copy_chapters', 'a number given');
      end if;
      if nullif(btrim(coalesce(work #>> '{keep,address}', '')), '') is null then
        return clean_title || ': NOT deleted, the page to keep has no address';
      end if;
      select count(*) into matches from public.stories as kept
      join public.classic_works on classic_works.story_id = kept.id
      join public.classic_authors on classic_authors.id = kept.classic_author_id
      where kept.slug = work #>> '{keep,address}' and kept.deleted_at is null and kept.id <> saved_story_id
        and kept.title = work #>> '{keep,title}' and classic_authors.name = work #>> '{keep,author}'
        and kept.language_code = work ->> 'language'
        and (select count(*) from public.chapters where chapters.story_id = kept.id
             and chapters.status = 'published' and chapters.deleted_at is null) = (work #>> '{keep,chapters}')::integer;
      if matches <> 1 then
        return clean_title || ': NOT deleted, the page to keep is not live and complete under its address';
      end if;
    end if;
    if exists (select 1 from public.stories as editions
               where editions.edition_of_story_id = saved_story_id and editions.deleted_at is null) then
      return clean_title || ': NOT deleted, it has other editions';
    end if;
    update public.stories set deleted_at = now() where stories.id = saved_story_id;
    update public.chapters set deleted_at = now()
    where chapters.story_id = saved_story_id and chapters.deleted_at is null;
    get diagnostics removed = row_count;
    delete from public.classic_works where classic_works.story_id = saved_story_id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason)
    values (owner_id, 'classics.deleted', 'stories', saved_story_id::text, classics_id,
      case when coalesce((work ->> 'hidden')::boolean, false) then 'Hidden incomplete book deleted: '
        else 'Second copy deleted: ' end || (work ->> 'delete'));
    return clean_title || ': deleted (' || removed || ' chapters)';
  end if;
  -- Step 2: the author (one row per name). "author_died": null (a living or unknown author, such as
  -- a modern anthem's lyricist, LIVING-1) saves an author with no year of death.
  insert into public.classic_authors (name, died_year) values (work ->> 'author', (work ->> 'author_died')::integer)
  on conflict (name) do nothing;
  select classic_authors.id into author_id from public.classic_authors where classic_authors.name = work ->> 'author';
  -- Step 3: the story, found again by title, author, language and translator when an earlier part already made it.
  -- The first classics (the demo top-up of 24 Oct 2026) were published before Staff › Classics
  -- and have no classic_works row, so the row is not required here; Step 3c adds it.
  saved_story_id := pg_temp.find_classic(work, array[clean_title, old_title]);
  -- Step 3k, own page by address (OWN-PAGE, 23 Dec 2026): before LABELS-1, 62 books were written onto
  -- the page of another book with the same title (another language, edition or town). A work with
  -- "own_page": {"from": "<slug of that live page>", "live_source": "<the source that page holds>"}
  -- gets a page of its own; the live page and its readers stay as they are. It is refused, and
  -- nothing changes, when the address is not a live classic or when that page holds
  -- another source than "live_source". A work whose own page exists (found by its title, author and
  -- source: a second run, or the live page's own book) goes on there as any load does.
  if work ? 'own_page' then
    select stories.id into own_story_id from public.stories
    join public.classic_works on classic_works.story_id = stories.id
    where stories.classic_author_id = author_id and stories.title = clean_title and stories.deleted_at is null
      and pg_temp.same_source(classic_works.source_url, work ->> 'source_url')
    order by stories.created_at limit 1;
    if own_story_id is not null then
      saved_story_id := own_story_id;
    else
      select stories.id, classic_works.source_url into from_story_id, from_source from public.stories
      join public.classic_works on classic_works.story_id = stories.id
      where to_jsonb(stories) ->> 'slug' = work #>> '{own_page,from}' and stories.deleted_at is null;
      if from_story_id is null then
        return clean_title || ': NOT loaded, ' || coalesce(work #>> '{own_page,from}', 'no address')
          || ' is not a live classic';
      end if;
      if pg_temp.same_source(from_source, work #>> '{own_page,live_source}') is not true then
        return clean_title || ': NOT loaded, ' || (work #>> '{own_page,from}') || ' holds another source ('
          || coalesce(from_source, 'none') || ')';
      end if;
      if pg_temp.same_source(from_source, work ->> 'source_url') then
        return clean_title || ': NOT loaded, ' || (work #>> '{own_page,from}') || ' already holds this source';
      end if;
      if saved_story_id is not null and saved_story_id <> from_story_id then
        return clean_title || ': NOT loaded, the book is found on another page than ' || (work #>> '{own_page,from}');
      end if;
      saved_story_id := null; -- a new page, made below as for any new work
    end if;
  end if;
  -- Step 3l, the source guard (23 Dec 2026): until LABELS-1 a book was found by author and title
  -- alone, so a second book with the same title was written over the first one's page. A work with
  -- text is now refused when the live page it found was loaded from another source, unless it names
  -- that source in "replaces_source" (a source swap staff chose). Nothing on the page changes and the
  -- run goes on; the answer says "NOT loaded". "same_source_as" lists older addresses of its own
  -- source (a moved page) that count as the same.
  if saved_story_id is not null and jsonb_typeof(work -> 'chapters') = 'array'
     and jsonb_array_length(work -> 'chapters') > 0
     and not coalesce((work ->> 'details_only')::boolean, false)
     and not coalesce((work ->> 'labels_only')::boolean, false) then
    select classic_works.source_url into live_source from public.classic_works
    where classic_works.story_id = saved_story_id;
    if pg_temp.same_source(live_source, work ->> 'source_url') is false
       and not coalesce(work -> 'replaces_source' ? live_source, false)
       and not coalesce(work -> 'same_source_as' ? live_source, false) then
      raise notice 'source_guard: % (%) NOT loaded, the live page % holds another source: %',
        clean_title, work ->> 'id', (select coalesce(to_jsonb(stories) ->> 'slug', stories.id::text) from public.stories where stories.id = saved_story_id), live_source;
      return clean_title || ': NOT loaded, the live page holds a book from another source (' || live_source || ')';
    end if;
  end if;
  -- A work sent only for its details is never created here (Step 3d keeps its text alone).
  if saved_story_id is null and (coalesce((work ->> 'details_only')::boolean, false)
                                 or coalesce((work ->> 'labels_only')::boolean, false)) then
    return clean_title || ': not found, nothing to save';
  end if;
  -- Step 3j: a work with "labels_only": true corrects only a loaded book's label (LABELS-1; Robert,
  -- 23 Dec 2026: "On the tags we should never have the translators"): its title and author, found
  -- under "was_title" and "was_author", and an empty translator credit. Its blurb, form, rating,
  -- text and address (slug) stay as they are. A second run finds nothing to change.
  if saved_story_id is not null and coalesce((work ->> 'labels_only')::boolean, false) then
    if exists (select 1 from public.stories where stories.id = saved_story_id
         and (stories.title is distinct from clean_title or stories.classic_author_id is distinct from author_id)) then
      insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
      select owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
        'Cover label corrected: no translator or author in the title (Robert, 23 Dec 2026)',
        jsonb_build_object('title', stories.title, 'classic_author_id', stories.classic_author_id),
        jsonb_build_object('title', clean_title, 'classic_author_id', author_id)
      from public.stories where stories.id = saved_story_id;
      update public.stories set title = clean_title, classic_author_id = author_id where stories.id = saved_story_id;
      repaired := 1;
    end if;
    if pg_temp.fill_translator(saved_story_id, work, owner_id) then
      repaired := repaired + 1;
    end if;
    -- "clear_translator_name": a credit an earlier load wrote that the source doesn't give (the
    -- Gothic Bible's "Wulfila"). It goes, with its year and rights, only while the saved credit is
    -- still exactly that value, so a credit staff changed stays.
    if work ->> 'clear_translator_name' is not null and exists (select 1 from public.classic_works
         where classic_works.story_id = saved_story_id and classic_works.translator_name = work ->> 'clear_translator_name') then
      insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
      select owner_id, 'classics.work_saved', 'classic_works', saved_story_id::text, classics_id,
        'Translator credit removed: the source names no translator (23 Dec 2026)',
        jsonb_build_object('translator_name', classic_works.translator_name, 'translator_died_year', classic_works.translator_died_year,
          'translation_rights', classic_works.translation_rights),
        jsonb_build_object('translator_name', null, 'translator_died_year', null, 'translation_rights', null)
      from public.classic_works where classic_works.story_id = saved_story_id;
      update public.classic_works set translator_name = null, translator_died_year = null, translation_rights = null
      where classic_works.story_id = saved_story_id and classic_works.translator_name = work ->> 'clear_translator_name';
      repaired := repaired + 1;
    end if;
    -- "source_title_from" and "source_title_to": the source note readers see under the book, changed
    -- only while it still reads exactly "from", so a note staff wrote stays (coordinator, 27 Dec 2026:
    -- a CC BY-SA translation must name its translator and licence, as When God Is Born now does).
    if work ->> 'source_title_to' is not null and exists (select 1 from public.classic_works
         where classic_works.story_id = saved_story_id and classic_works.source_title = work ->> 'source_title_from') then
      insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
      select owner_id, 'classics.work_saved', 'classic_works', saved_story_id::text, classics_id,
        'Source note corrected: the licence asks for the translator and the licence (27 Dec 2026)',
        jsonb_build_object('source_title', classic_works.source_title), jsonb_build_object('source_title', work ->> 'source_title_to')
      from public.classic_works where classic_works.story_id = saved_story_id;
      update public.classic_works set source_title = work ->> 'source_title_to'
      where classic_works.story_id = saved_story_id and classic_works.source_title = work ->> 'source_title_from';
      repaired := repaired + 1;
    end if;
    return clean_title || case when repaired > 0 then ': label corrected' else ': label already right' end;
  end if;
  -- A work with "flags_only": true (and "details_only": true) saves only its historical-document
  -- note, views line and mature flag (Step 3g), the countries where it is hidden (Step 3b) and an
  -- empty translator credit (fill_translator): its title, blurb, form, rating apart from the note's
  -- Adult, source and text stay exactly as they are (MATURE-2, 23 Dec 2026).
  if saved_story_id is not null and coalesce((work ->> 'flags_only')::boolean, false) then
    -- The Adult rating (only "18_plus"; build-load-sql.py allows it only for a work in
    -- keep-hidden-ids.txt, coordinator 1 Jan 2027) and the mature flag are saved before the countries
    -- change, so the book is never open anywhere below Adult.
    if work ? 'rating' then
      if work ->> 'rating' is distinct from '18_plus' then
        raise exception 'a flags_only row may only set the rating 18_plus (%)', clean_title;
      end if;
      update public.stories set rating = '18_plus' where stories.id = saved_story_id and stories.rating <> '18_plus';
      get diagnostics matches = row_count;
      if matches > 0 then
        insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
        values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
          'Rating set from the pack', jsonb_build_object('rating', '18_plus'));
      end if;
      repaired := matches;
    end if;
    repaired := repaired + (pg_temp.save_classic_flags(saved_story_id, work, owner_id))::integer
      + (pg_temp.save_classic_countries(saved_story_id, work, owner_id))::integer
      + (pg_temp.fill_translator(saved_story_id, work, owner_id))::integer
      + (pg_temp.save_classic_reasons(saved_story_id, work, owner_id))::integer;
    return clean_title || case when repaired > 0 then ': flags saved' else ': flags already right' end;
  end if;
  -- The work's form: Plays exists from FORMS-1 (27 Nov 2026); a database without it yet files a
  -- play under Fiction, and the next run moves it.
  if not exists (select 1 from public.categories where categories.slug = work ->> 'category') then
    work := jsonb_set(work, '{category}', '"fiction"');
  end if;
  details := jsonb_build_object('title', clean_title, 'blurb', coalesce(work ->> 'blurb', ''),
    'language_code', work ->> 'language', 'rating', work ->> 'rating', 'content_note', '',
    'author_id', author_id, 'category_slug', work ->> 'category');
  -- The form's id, checked on its own line: called inside the query below, the platform's check
  -- missed an author this call had just added (华严五教止观, a corrected author name, 26 Dec 2026).
  -- Step 3m, the move guard (coordinator, 1 Jan 2027). The loader matches chapters by number, so a whole row
  -- that folds a piece back, puts a missing chapter in or drops one moves text to other chapters. It runs
  -- when the chapter count differs from the live book's, and whenever the row names "moves_from" (the first
  -- chapter whose text changes; 1 when the row gives none), so a fold plus an insert that keeps the count is
  -- caught too. A row whose chapters in this part already match the live book, with the right count, passes
  -- (a second run). When any chapter from "moves_from" on has a like, a comment, a reading place or a comment
  -- on chosen words, the book is skipped whole, before anything is changed, and named by its title only; the
  -- next book of the part goes on.
  -- Between two parts of one book a reader may like or open a later chapter. The later part is then skipped
  -- while an earlier one already went in, and the book is half moved. That must not pass quietly: when the
  -- chapter at "moves_from" already holds its new text ("moves_md5", from the builder) and this part starts
  -- after it, the run stops with an error, and the book needs repair at once. A row without "moves_md5"
  -- can't tell, so any skipped part after the first stops the run too.
  if saved_story_id is not null and jsonb_array_length(coalesce(work -> 'chapters', '[]'::jsonb)) > 0
     and (work ->> 'chapter_total') is not null then
    move_from := coalesce((work ->> 'moves_from')::integer, 1);
    move_live := (select count(*) from public.chapters where chapters.story_id = saved_story_id and chapters.deleted_at is null);
    -- Fewer live chapters than the total and no "moves_from": a new book loading in parts, or one that
    -- grows at the end. Only a chapter of this part that is already live at its number with another text or
    -- title moves text; a part that only adds chapters goes on (coordinator, 1 Jan 2027).
    move_check := case
      when (work ->> 'moves_from') is not null then exists (
        select 1 from jsonb_array_elements(work -> 'chapters') as carried
        where not exists (select 1 from public.chapters
          where chapters.story_id = saved_story_id and chapters.deleted_at is null
            and chapters.position = (carried ->> 'position')::integer
            and chapters.draft_body = public.check_chapter_text_for_language(carried ->> 'body', work ->> 'language')
            and chapters.draft_title = left(public.normalise_letters_for(btrim(carried ->> 'title'), work ->> 'language'), 200)))
        or move_live <> (work ->> 'chapter_total')::integer
      when move_live > (work ->> 'chapter_total')::integer then true
      when move_live < (work ->> 'chapter_total')::integer then exists (
        select 1 from jsonb_array_elements(work -> 'chapters') as carried
        join public.chapters on chapters.story_id = saved_story_id and chapters.deleted_at is null
          and chapters.position = (carried ->> 'position')::integer
        where chapters.draft_body is distinct from public.check_chapter_text_for_language(carried ->> 'body', work ->> 'language')
          or chapters.draft_title is distinct from left(public.normalise_letters_for(btrim(carried ->> 'title'), work ->> 'language'), 200))
      else false end;
  else
    move_check := false;
  end if;
  if move_check then
    -- Vera, 1 Jan 2027: the chapters that move are locked first, so no like, comment or reading place can
    -- arrive between the check and the move (a new one waits until the part is done). The check gives only
    -- yes or no, one exists over the four kinds; nothing found is printed, and a skipped book keeps
    -- everything, a member's things included.
    perform chapters.id from public.chapters
    where chapters.story_id = saved_story_id and chapters.position >= move_from and chapters.deleted_at is null
    for update;
    move_found := exists (select 1 from public.chapter_likes join public.chapters on chapters.id = chapter_likes.chapter_id
        where chapters.story_id = saved_story_id and chapters.position >= move_from and chapters.deleted_at is null)
      or exists (select 1 from public.comments join public.chapters on chapters.id = comments.chapter_id
        where chapters.story_id = saved_story_id and chapters.position >= move_from and chapters.deleted_at is null)
      or exists (select 1 from public.reading_positions join public.chapters on chapters.id = reading_positions.chapter_id
        where chapters.story_id = saved_story_id and chapters.position >= move_from and chapters.deleted_at is null);
    -- A comment on chosen words is a row of public.comments too, so the second exists covers it.
    if move_found then
      move_first := (select min((carried ->> 'position')::integer) from jsonb_array_elements(work -> 'chapters') as carried);
      if move_first > move_from and ((work ->> 'moves_md5') is null or exists (
           select 1 from public.chapters where chapters.story_id = saved_story_id and chapters.deleted_at is null
             and chapters.position = move_from and md5(chapters.draft_body) = work ->> 'moves_md5')) then
        raise exception '%: half moved, repair now', clean_title;
      end if;
      raise notice '%: skipped by the move guard', clean_title;
      return clean_title || ': skipped by the move guard';
    end if;
  end if;
  details_category := public.classic_story_category(details);
  if saved_story_id is not null and exists (select 1 from public.stories where stories.id = saved_story_id
       and (stories.blurb is distinct from details ->> 'blurb'
            or stories.category_id is distinct from details_category
            or stories.classic_author_id is distinct from author_id
            or stories.title is distinct from clean_title)) then
    -- Step 3a: a story already loaded keeps its settings; only a rewritten blurb and a new form
    -- (a play moved to Plays) are saved. The blurb is also the page's description for search
    -- engines and link previews (CALM-9s).
    -- A title saved with the Romanian swap in another language gets its own letters back
    -- (CLASSICS-ALPHABET); its address (slug) stays, so links keep working.
    update public.stories set blurb = details ->> 'blurb', category_id = details_category,
      title = clean_title, classic_author_id = author_id -- a corrected author name ("was_author")
    where stories.id = saved_story_id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Blurb or form updated after the book-by-book check (27 Nov 2026)', public.classic_work_json(saved_story_id));
  end if;
  if saved_story_id is null then
    saved_story_id := public.classic_upsert_story(null, details, public.classic_story_category(details));
    -- A translation names its translator and why it may be shown (TRANSLATE-1);
    -- a work in its own language leaves the three translation fields empty.
    insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
      first_published_year, added_by_user_id, details_checked,
      translator_name, translator_died_year, translation_rights, translation_licence_url)
    values (saved_story_id, (work ->> 'kind')::public.classic_kind,
      split_part(coalesce(work ->> 'original_language', work ->> 'language'), '-', 1), -- 'zh' for zh-TW
      work ->> 'source_title', work ->> 'source_url', (work ->> 'first_published')::integer, owner_id, true,
      work ->> 'translator_name', (work ->> 'translator_died_year')::integer, work ->> 'translation_rights',
      work ->> 'translation_licence_url');
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Bulk load of public-domain classics (Robert, 26 Nov 2026)', public.classic_work_json(saved_story_id));
  end if;
  -- Step 3c: no classic should say "Source to be added." (Robert, 12 Dec 2026). A story found
  -- without its classic_works row gets one, and a row whose source is empty takes the pack's.
  -- A source staff already saved is never overwritten.
  if saved_story_id is not null and not exists (select 1 from public.classic_works
       where classic_works.story_id = saved_story_id) then
    insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
      first_published_year, added_by_user_id, details_checked,
      translator_name, translator_died_year, translation_rights, translation_licence_url)
    values (saved_story_id, (work ->> 'kind')::public.classic_kind,
      split_part(coalesce(work ->> 'original_language', work ->> 'language'), '-', 1), -- 'zh' for zh-TW
      work ->> 'source_title', work ->> 'source_url', (work ->> 'first_published')::integer, owner_id, true,
      work ->> 'translator_name', (work ->> 'translator_died_year')::integer, work ->> 'translation_rights',
      work ->> 'translation_licence_url');
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Source and details added to an early classic (Robert, 12 Dec 2026)', public.classic_work_json(saved_story_id));
  elsif saved_story_id is not null and nullif(btrim(coalesce(work ->> 'source_url', '')), '') is not null
        and exists (select 1 from public.classic_works where classic_works.story_id = saved_story_id
                    and (nullif(btrim(coalesce(classic_works.source_title, '')), '') is null
                         or nullif(btrim(coalesce(classic_works.source_url, '')), '') is null)) then
    update public.classic_works set source_title = work ->> 'source_title', source_url = work ->> 'source_url'
    where classic_works.story_id = saved_story_id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Missing source added (Robert, 12 Dec 2026)', public.classic_work_json(saved_story_id));
  end if;
  -- Step 3k: an empty translator credit takes the pack's (LABELS-1, 23 Dec 2026; see fill_translator).
  if saved_story_id is not null then
    perform pg_temp.fill_translator(saved_story_id, work, owner_id);
  end if;
  -- Step 3f: two books once shared this title and author, and the other one made this entry (19 Dec
  -- 2026). "replaces_source" lists the other books' addresses: only a source that is still one of
  -- them is replaced by this book's own, with its translator credit, so one staff saved themselves stays.
  if saved_story_id is not null and work ? 'replaces_source' and exists (select 1 from public.classic_works
       where classic_works.story_id = saved_story_id and classic_works.source_url <> work ->> 'source_url'
         and work -> 'replaces_source' ? classic_works.source_url) then
    update public.classic_works set source_title = work ->> 'source_title', source_url = work ->> 'source_url',
      translator_name = work ->> 'translator_name', translator_died_year = (work ->> 'translator_died_year')::integer,
      translation_rights = work ->> 'translation_rights', first_published_year = (work ->> 'first_published')::integer
    where classic_works.story_id = saved_story_id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Source of another edition with the same title corrected (19 Dec 2026)', public.classic_work_json(saved_story_id));
  end if;
  -- Step 3b: a work still protected in some countries (Orwell in the United States, Peter Pan in
  -- the United Kingdom; Robert, 27 Nov 2026) is hidden there through COUNTRY-1's column, which
  -- also keeps it out of sitemaps and marks its pages noindex (CALM-9s). This runs on every part,
  -- before Step 5 publishes anything, so the work is never shown in those countries, not even for
  -- a moment. A work without the field is left as it is.
  perform pg_temp.save_classic_countries(saved_story_id, work, owner_id);
  -- Step 3e: an anthem says what kind it is and whose it is (ANTHEM-FLAGS; Robert, 16 Dec 2026,
  -- 19:39 UTC): "anthem_kind" (national_official, regional, town or historic) and "flag_country"
  -- (ISO 3166, two letters). Only a national_official anthem shows its country's flag. A second
  -- run corrects them; a work without the fields is left as it is.
  if work ? 'anthem_kind' and exists (select 1 from public.classic_works
       where classic_works.story_id = saved_story_id
         and (classic_works.anthem_kind, classic_works.flag_country) is distinct from
             (nullif(work ->> 'anthem_kind', ''), upper(nullif(work ->> 'flag_country', '')))) then
    update public.classic_works
    set anthem_kind = nullif(work ->> 'anthem_kind', ''), flag_country = upper(nullif(work ->> 'flag_country', ''))
    where classic_works.story_id = saved_story_id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Anthem kind and country (Robert, 16 Dec 2026)',
      jsonb_build_object('anthem_kind', work -> 'anthem_kind', 'flag_country', work -> 'flag_country'));
  end if;
  -- Step 3f: a pack may choose the Label cover's colour, one of the twelve new-look keys
  -- (CLASSIC-COLOUR-1; Robert, 17 Dec 2026: scripture takes the darkest colour, "ink"). It
  -- replaces the colour the story's ID gave it, on a first load and on a details_only re-run;
  -- a work without the field keeps its colour, and a cover staff changed away from the drawn
  -- Label is left alone. public.set_classic_cover_colour() refuses a key outside the twelve.
  if work ? 'cover_colour'
     and public.set_classic_cover_colour(saved_story_id, lower(btrim(work ->> 'cover_colour'))) then
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Cover colour from the pack (Robert, 17 Dec 2026)',
      jsonb_build_object('cover_colour', work -> 'cover_colour'));
  end if;
  -- Step 3g: a historical document (HISTDOC-1, board B25; Robert, 18 Dec 2026, 07:02 UTC). A pack
  -- with "context_note": "extremist_historical" makes the work Adult and puts it behind the
  -- historical-document gate; "context_note_views" is the staff-written line on what it argues for,
  -- one per interface language ({"en": "...", "ro": "..."}); "mature_content" sets the mature flag
  -- (MATURE-1). On a first load and on a details_only re-run; an empty context_note takes the
  -- work out from behind the gate (its rating stays). A work without the fields is left as it is.
  perform pg_temp.save_classic_flags(saved_story_id, work, owner_id);
  -- S1-E5-22: the rating reasons, saved right after the rating, before anything goes live.
  perform pg_temp.save_classic_reasons(saved_story_id, work, owner_id);
  -- Step 3h: a Chinese classic's language tag picks its font face (FONTS-SCRIPTS, PR 932): lzh,
  -- zh-TW, zh-HK and yue get the Traditional face, plain zh the Simplified one. A classic loaded
  -- before its pack was retagged (18 Dec 2026) takes the pack's tag on a first load or a
  -- details_only re-run. Only a move inside the Chinese family is made, so no other classic's
  -- language can change here; the story is a classic, found by its classic author above.
  if work ? 'language' and (work ->> 'language') in ('zh', 'lzh', 'zh-TW', 'zh-HK', 'yue', 'cmn')
     and exists (select 1 from public.stories where stories.id = saved_story_id
       and stories.classic_author_id is not null
       and stories.language_code in ('zh', 'lzh', 'zh-TW', 'zh-HK', 'yue', 'cmn')
       and stories.language_code is distinct from (work ->> 'language')) then
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
    select owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Chinese language tag from the pack, for the right font (18 Dec 2026)',
      jsonb_build_object('language_code', stories.language_code),
      jsonb_build_object('language_code', work ->> 'language')
    from public.stories where stories.id = saved_story_id;
    update public.stories set language_code = work ->> 'language' where stories.id = saved_story_id;
  end if;
  -- Step 3i: two December classics loaded with a code no reader can pick ('xx', and 'ron' for
  -- Romanian) take the pack's own (19 Dec 2026).
  if length(work ->> 'language') = 2 and exists (select 1 from public.stories where stories.id = saved_story_id
       and stories.classic_author_id is not null and stories.language_code in ('xx', 'ron')) then
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
    select owner_id, 'classics.work_saved', 'stories', saved_story_id::text, classics_id,
      'Language code corrected from the pack (19 Dec 2026)',
      jsonb_build_object('language_code', stories.language_code),
      jsonb_build_object('language_code', work ->> 'language')
    from public.stories where stories.id = saved_story_id;
    update public.stories set language_code = work ->> 'language' where stories.id = saved_story_id;
    update public.classic_works set original_language = work ->> 'language'
    where classic_works.story_id = saved_story_id and classic_works.original_language in ('xx', 'ron');
  end if;
  -- Step 3d: a work that only needed its details (Step 3c) keeps its text as it is.
  if coalesce((work ->> 'details_only')::boolean, false) then
    return clean_title || ': details saved';
  end if;
  -- Step 4: the chapters this part carries, each checked like a writer's chapter.
  -- CHAPTER-KINDS: each chapter may name its kind ("prologue", "epilogue", …; chapter_kinds()),
  -- "chapter" when it doesn't.
  for chapter in select * from jsonb_array_elements(work -> 'chapters') loop
    -- A chapter already in takes the kind the file gives it, so a second run can turn chapter 1
    -- into the prologue it is (CHAPTER-KINDS). Its text is checked in Step 4a below.
    update public.chapters set kind = coalesce(nullif(chapter ->> 'kind', ''), 'chapter')
    where chapters.story_id = saved_story_id
      and chapters.position = (chapter ->> 'position')::integer and chapters.deleted_at is null
      and chapters.kind <> coalesce(nullif(chapter ->> 'kind', ''), 'chapter');
    clean_body := public.check_chapter_text_for_language(chapter ->> 'body', work ->> 'language');
    clean_chapter_title := left(public.normalise_letters_for(btrim(chapter ->> 'title'), work ->> 'language'), 200);
    select chapters.* into saved_chapter from public.chapters where chapters.story_id = saved_story_id
      and chapters.position = (chapter ->> 'position')::integer and chapters.deleted_at is null;
    if saved_chapter.id is not null then
      -- Step 4a: a chapter already loaded. Same text and title: nothing to do. Otherwise the pack's
      -- version replaces it, as Staff › Classics' typo fix does (admin_fix_classic_typo).
      continue when saved_chapter.draft_body = clean_body and saved_chapter.draft_title = clean_chapter_title
        and (saved_chapter.status <> 'published'
             or (saved_chapter.published_body = clean_body and saved_chapter.published_title = clean_chapter_title));
      perform pg_temp.repair_classic_chapter(saved_chapter, clean_chapter_title, clean_body, owner_id);
      repaired := repaired + 1;
      continue;
    end if;
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      draft_saved_at, word_count, tell_followers, kind)
    values (saved_story_id, classics_id, public.chapter_code(), (chapter ->> 'position')::integer,
      clean_chapter_title, clean_body, now(),
      public.count_words(clean_body), false, coalesce(nullif(chapter ->> 'kind', ''), 'chapter'));
    added := added + 1;
  end loop;
  -- Step 4b: a work that now has fewer chapters (a title page or a contents list dropped) loses the
  -- chapters past its last one. Only the part that carries the last chapter does this.
  if exists (select 1 from jsonb_array_elements(work -> 'chapters') as carried
             where (carried ->> 'position')::integer = total) then
    update public.chapters set deleted_at = now()
    where chapters.story_id = saved_story_id and chapters.position > total and chapters.deleted_at is null;
    get diagnostics removed = row_count;
    -- The old mark is cleared first: the unique last-chapter index is checked row by row, so one
    -- statement that moves the mark can meet the old one (24 Dec 2026, a book that grows).
    update public.chapters set is_last = false
    where chapters.story_id = saved_story_id and chapters.deleted_at is null
      and chapters.status = 'published' and chapters.is_last and chapters.position <> total;
    update public.chapters set is_last = true
    where chapters.story_id = saved_story_id and chapters.deleted_at is null
      and chapters.status = 'published' and not chapters.is_last and chapters.position = total;
  end if;
  if repaired > 0 or removed > 0 then
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.text_set', 'stories', saved_story_id::text, classics_id,
      'Text repaired after the book-by-book check (27 Nov 2026)',
      jsonb_build_object('chapters_repaired', repaired, 'chapters_removed', removed));
  end if;
  if added > 0 then
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, after_values)
    values (owner_id, 'classics.text_set', 'stories', saved_story_id::text, classics_id,
      jsonb_build_object('chapters_added', added));
  end if;
  -- Step 4b: a collection we only partly have lists its missing parts in their place (B21, B22;
  -- Robert, 1 Dec 2026). Each comes after the chapter it follows (0 = before the first); a second
  -- run corrects a title and adds nothing twice. A work with no missing parts skips the step, so
  -- whole works also load into a database that doesn't have story_missing_parts yet.
  if jsonb_array_length(coalesce(work -> 'missing_parts', '[]'::jsonb)) > 0 then
    insert into public.story_missing_parts (story_id, after_position, sequence, title)
    select saved_story_id, (part ->> 'after_position')::integer, (part ->> 'sequence')::integer,
      left(public.normalise_letters_for(btrim(part ->> 'title'), work ->> 'language'), 200)
    from jsonb_array_elements(work -> 'missing_parts') as part
    on conflict (story_id, after_position, sequence) do update set title = excluded.title
    where story_missing_parts.title <> excluded.title;
  end if;
  -- Step 5: once every chapter is in, the last is marked and all go live in order.
  if (select count(*) from public.chapters where chapters.story_id = saved_story_id and chapters.deleted_at is null) = total
     and exists (select 1 from public.chapters where chapters.story_id = saved_story_id
                 and chapters.deleted_at is null and chapters.status <> 'published') then
    update public.chapters set is_last = false
    where chapters.story_id = saved_story_id and chapters.deleted_at is null and chapters.is_last and chapters.position <> total;
    update public.chapters set is_last = true
    where chapters.story_id = saved_story_id and chapters.deleted_at is null and not chapters.is_last and chapters.position = total;
    for live_chapter in select * from public.chapters
      where chapters.story_id = saved_story_id and chapters.deleted_at is null and chapters.status <> 'published'
      order by chapters.position
    loop
      perform public.chapter_publish_now(live_chapter);
      published := published + 1;
    end loop;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id)
    values (owner_id, 'classics.published', 'stories', saved_story_id::text, classics_id);
  end if;
  return format('%s: %s chapters added, %s published, %s repaired, %s removed',
    clean_title, added, published, repaired, removed);
end;
$loader$;

-- An author fix (the classics loader thread's ask, 16 Dec 2026): a pack line
-- {"author_fix": {"name": "...", "died_year": 1780, "rename_to": "...", "merge_into": "..."}}
-- corrects a classic author through Load classics, never through hand-written staging SQL. Each
-- key is optional: merge_into moves every story of "name" to that author and deletes the empty
-- row (or renames "name" to it when no such author exists yet); rename_to renames, refusing a
-- name another author already has; died_year sets the year ("died_year": null for a living or
-- unknown author, LIVING-1). Every change goes to the audit log. A second run changes nothing.
create or replace function pg_temp.fix_classic_author(fix jsonb) returns text
language plpgsql as $fixer$
declare
  owner_id uuid;
  classics_id uuid := public.classics_account_id();
  author public.classic_authors;
  target public.classic_authors;
  wanted_name text := btrim(fix ->> 'name');
  new_name text;
  moved integer := 0;
  done text[] := '{}';
begin
  -- Step 1: the owner account stands in as the staff member, as in load_classic().
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if owner_id is null then
    raise exception 'No owner account was found in staff_roles; give your account the owner role first.';
  end if;
  select * into author from public.classic_authors where classic_authors.name = wanted_name;
  if not found then
    return wanted_name || ': no such author, nothing fixed';
  end if;
  -- Step 2: merge into another author, or take its name when it doesn't exist yet.
  new_name := btrim(fix ->> 'merge_into');
  if new_name is not null and new_name <> author.name then
    select * into target from public.classic_authors where classic_authors.name = new_name;
    if found then
      update public.stories set classic_author_id = target.id where stories.classic_author_id = author.id;
      get diagnostics moved = row_count;
      -- The merged author's address keeps working: it redirects to the author that stays (AUTHOR-1a).
      perform public.classic_author_merged(author.id, target.id);
      delete from public.classic_authors where classic_authors.id = author.id;
      done := done || format('merged into %s (%s stories moved)', new_name, moved);
      insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
      values (owner_id, 'classics.author_fixed', 'classic_authors', target.id::text, classics_id,
        'Author merged (classics loader thread, 16 Dec 2026)',
        jsonb_build_object('author_id', author.id, 'name', author.name, 'died_year', author.died_year),
        jsonb_build_object('author_id', target.id, 'name', target.name, 'stories_moved', moved));
      author := target;
    else
      fix := fix || jsonb_build_object('rename_to', new_name);
    end if;
  end if;
  -- Step 3: a new name, kept unique (classic_authors.name is unique).
  new_name := btrim(fix ->> 'rename_to');
  if new_name is not null and new_name <> author.name then
    if exists (select 1 from public.classic_authors where classic_authors.name = new_name) then
      raise exception '%: "%" is already an author; use merge_into to join them', author.name, new_name;
    end if;
    update public.classic_authors set name = new_name, updated_at = now() where classic_authors.id = author.id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
    values (owner_id, 'classics.author_fixed', 'classic_authors', author.id::text, classics_id,
      'Author renamed (classics loader thread, 16 Dec 2026)',
      jsonb_build_object('name', author.name), jsonb_build_object('name', new_name));
    done := done || format('renamed to %s', new_name);
    author.name := new_name;
  end if;
  -- Step 4: the year of death; null is a value of its own (LIVING-1).
  if fix ? 'died_year' and (fix ->> 'died_year')::integer is distinct from author.died_year then
    update public.classic_authors set died_year = (fix ->> 'died_year')::integer, updated_at = now()
    where classic_authors.id = author.id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
    values (owner_id, 'classics.author_fixed', 'classic_authors', author.id::text, classics_id,
      'Author year of death corrected (classics loader thread, 16 Dec 2026)',
      jsonb_build_object('died_year', author.died_year), jsonb_build_object('died_year', fix -> 'died_year'));
    done := done || format('died_year %s', coalesce(fix ->> 'died_year', 'none'));
  end if;
  if cardinality(done) = 0 then
    return wanted_name || ': nothing to fix';
  end if;
  return wanted_name || ': ' || array_to_string(done, ', ');
end;
$fixer$;

-- A wrong copy found by its web address (MIXED-COPIES, 23 Dec 2026; content/classics/plan-2026-12/
-- mixed-copies.csv): a live classic that is a whole second copy of another one but carries a
-- different translator's credit. Title, author and translator can't tell the two apart, so a pack
-- line names both by address:
-- {"copy_by_address": {"step": "hide" | "unhide" | "delete", "remove": "<slug>", "keep": "<slug>",
--   "wrong_translator": "<the credit the wrong copy carries>", "reason": "..."}}
-- Every step first checks, and changes nothing unless all of these hold: the copy to remove exists
-- under that address and is a classic; the copy to keep exists under its address, is another classic
-- in the same language with every chapter live; both hold the same chapters with the same text, one
-- by one (the copy to remove is compared by its last live text, which a hide keeps); the copy to
-- remove still carries the wrong credit and the kept copy does not.
-- "hide" takes the copy off the site and can be undone: its chapters go back to drafts, as the
-- "withdraw" step does, and the audit row records the moment. "unhide" undoes exactly that hide:
-- the chapters it stamped go live again with their dates unchanged (no new publish date, revision
-- or notification). "delete" needs the hide first; it moves the readers to the kept copy (library
-- shelf, follow, like, reading lists, reading place, chapter likes and comments, each chapter to
-- the kept chapter with the same number; a reader who already has the kept copy keeps theirs), then
-- deletes the copy the way Step 1c does. The old address is not redirected: the site has no story
-- redirect, so the old link shows "not found" (a builder change, not a loader one).
-- Safe to run twice: a second hide, unhide or delete answers that it is already done.
-- The run's log shows only what psql writes to its error stream, so the wrapper below says every
-- answer as a notice and stops the part on a refusal ("NOT ..."): the part is one transaction, so the
-- other orders in it are undone too, and the run fails where everyone can see it.
create or replace function pg_temp.copy_by_address_answer(order_given jsonb) returns text
language plpgsql as $bycopy$
declare
  owner_id uuid;
  classics_id uuid := public.classics_account_id();
  step text := order_given ->> 'step';
  remove_slug text := order_given ->> 'remove';
  keep_slug text := order_given ->> 'keep';
  wrong_name text := order_given ->> 'wrong_translator';
  removed_story public.stories;
  kept_story public.stories;
  removed_credit text;
  kept_credit text;
  hidden_at timestamptz;
  changed integer := 0;
  moved jsonb := '{}'::jsonb;
  counted integer;
begin
  -- Step 1: the order is whole, and the owner account stands in as the staff member.
  if step is null or step not in ('hide', 'unhide', 'delete') or remove_slug is null or keep_slug is null
     or wrong_name is null or btrim(coalesce(order_given ->> 'reason', '')) = '' then
    raise exception 'copy_by_address needs step (hide, unhide or delete), remove, keep, wrong_translator and reason';
  end if;
  if remove_slug = keep_slug then
    return remove_slug || ': NOT changed, the two addresses are the same';
  end if;
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if owner_id is null then
    raise exception 'No owner account was found in staff_roles; give your account the owner role first.';
  end if;
  -- Step 2: both addresses. A copy already deleted answers so (a second run of "delete").
  select * into removed_story from public.stories where stories.slug = remove_slug;
  if removed_story.id is null then
    return remove_slug || ': NOT changed, no story has this address';
  end if;
  if removed_story.deleted_at is not null then
    return remove_slug || case when step = 'delete' then ': already deleted' else ': NOT changed, it is deleted' end;
  end if;
  select * into kept_story from public.stories where stories.slug = keep_slug and stories.deleted_at is null;
  if kept_story.id is null then
    return remove_slug || ': NOT changed, the copy to keep (' || keep_slug || ') is not on the site';
  end if;
  -- Step 3: both are classics in the same language, and neither is a later edition of another book.
  select classic_works.translator_name into removed_credit from public.classic_works
  where classic_works.story_id = removed_story.id;
  if not found then
    return remove_slug || ': NOT changed, it is not a classic';
  end if;
  select classic_works.translator_name into kept_credit from public.classic_works
  where classic_works.story_id = kept_story.id;
  if not found then
    return remove_slug || ': NOT changed, the copy to keep is not a classic';
  end if;
  if removed_story.language_code is distinct from kept_story.language_code
     or removed_story.edition_of_story_id is not null or kept_story.edition_of_story_id is not null then
    return remove_slug || ': NOT changed, the two copies are not the same kind of book';
  end if;
  if exists (select 1 from public.stories as editions
             where editions.edition_of_story_id = removed_story.id and editions.deleted_at is null) then
    return remove_slug || ': NOT changed, it has other editions';
  end if;
  -- Step 4: the credits are as recorded: the wrong one on the copy to remove, another on the kept copy.
  if removed_credit is distinct from wrong_name then
    return remove_slug || ': NOT changed, its credit is ' || coalesce('"' || removed_credit || '"', 'empty')
      || ', not the wrong one recorded';
  end if;
  if kept_credit is not distinct from wrong_name then
    return remove_slug || ': NOT changed, the copy to keep carries the same credit';
  end if;
  -- Step 5: the kept copy is whole on the site.
  if not exists (select 1 from public.chapters where chapters.story_id = kept_story.id and chapters.deleted_at is null)
     or exists (select 1 from public.chapters where chapters.story_id = kept_story.id
                and chapters.deleted_at is null and chapters.status <> 'published') then
    return remove_slug || ': NOT changed, the copy to keep is not complete on the site';
  end if;
  -- Step 6: the same chapters with the same text, one by one.
  if (select count(*) from public.chapters where chapters.story_id = removed_story.id and chapters.deleted_at is null)
     <> (select count(*) from public.chapters where chapters.story_id = kept_story.id and chapters.deleted_at is null)
     or exists (
       select 1 from public.chapters as removed_chapter
       left join public.chapters as kept_chapter on kept_chapter.story_id = kept_story.id
         and kept_chapter.position = removed_chapter.position and kept_chapter.deleted_at is null
       where removed_chapter.story_id = removed_story.id and removed_chapter.deleted_at is null
         and (kept_chapter.id is null or removed_chapter.published_body is null
              or removed_chapter.published_body is distinct from kept_chapter.published_body)) then
    return remove_slug || ': NOT changed, its text is not the same as the copy to keep';
  end if;
  -- Step 7: the hide still in force, if any: a hide row whose moment its chapters still carry as
  -- drafts (an undone hide clears that moment, so it no longer counts).
  select (audit_log.after_values ->> 'hidden_at')::timestamptz into hidden_at from public.audit_log
  where audit_log.action = 'classics.hidden_by_address' and audit_log.target_id = removed_story.id::text
    and exists (select 1 from public.chapters where chapters.story_id = removed_story.id and chapters.deleted_at is null
                and chapters.status = 'draft'
                and chapters.unpublished_at = (audit_log.after_values ->> 'hidden_at')::timestamptz)
  order by (audit_log.after_values ->> 'hidden_at')::timestamptz desc limit 1;

  if step = 'hide' then
    if hidden_at is not null then
      return remove_slug || ': already hidden';
    end if;
    hidden_at := clock_timestamp();
    update public.chapters set status = 'draft', unpublished_at = hidden_at
    where chapters.story_id = removed_story.id and chapters.status = 'published' and chapters.deleted_at is null;
    get diagnostics changed = row_count;
    if changed = 0 then
      return remove_slug || ': NOT hidden, it has no live chapter';
    end if;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.hidden_by_address', 'stories', removed_story.id::text, classics_id,
      'Wrong copy hidden, kept ' || keep_slug || ': ' || (order_given ->> 'reason'),
      jsonb_build_object('hidden_at', hidden_at, 'chapters', changed, 'keep', keep_slug));
    return remove_slug || ': hidden (' || changed || ' chapters back to drafts)';
  end if;

  if step = 'unhide' then
    if hidden_at is null then
      return remove_slug || ': NOT changed, it was not hidden by address';
    end if;
    -- Back exactly as it was: the same chapters live again, their publish dates untouched.
    update public.chapters set status = 'published', unpublished_at = null
    where chapters.story_id = removed_story.id and chapters.status = 'draft' and chapters.deleted_at is null
      and chapters.unpublished_at = hidden_at;
    get diagnostics changed = row_count;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
    values (owner_id, 'classics.unhidden_by_address', 'stories', removed_story.id::text, classics_id,
      'Hide undone: ' || (order_given ->> 'reason'), jsonb_build_object('chapters', changed, 'hidden_at', hidden_at));
    return remove_slug || ': unhidden (' || changed || ' chapters live again)';
  end if;

  -- step = 'delete': only after the hide, and only while no chapter is live.
  if hidden_at is null or exists (select 1 from public.chapters where chapters.story_id = removed_story.id
                                  and chapters.status = 'published' and chapters.deleted_at is null) then
    return remove_slug || ': NOT deleted, hide it first';
  end if;
  -- Step 8: the readers move to the kept copy; a reader who already has it keeps their own row.
  update public.library_entries set story_id = kept_story.id
  where library_entries.story_id = removed_story.id and not exists (select 1 from public.library_entries as mine
    where mine.user_id = library_entries.user_id and mine.story_id = kept_story.id);
  get diagnostics counted = row_count; moved := moved || jsonb_build_object('library', counted);
  update public.follows_stories set story_id = kept_story.id
  where follows_stories.story_id = removed_story.id and not exists (select 1 from public.follows_stories as mine
    where mine.user_id = follows_stories.user_id and mine.story_id = kept_story.id);
  get diagnostics counted = row_count; moved := moved || jsonb_build_object('follows', counted);
  update public.story_likes set story_id = kept_story.id
  where story_likes.story_id = removed_story.id and not exists (select 1 from public.story_likes as mine
    where mine.user_id = story_likes.user_id and mine.story_id = kept_story.id);
  get diagnostics counted = row_count; moved := moved || jsonb_build_object('likes', counted);
  update public.reading_list_stories set story_id = kept_story.id
  where reading_list_stories.story_id = removed_story.id and not exists (select 1 from public.reading_list_stories as mine
    where mine.list_id = reading_list_stories.list_id and mine.story_id = kept_story.id);
  get diagnostics counted = row_count; moved := moved || jsonb_build_object('reading_lists', counted);
  update public.reading_positions set story_id = kept_story.id, chapter_id = kept_chapter.id
  from public.chapters as removed_chapter, public.chapters as kept_chapter
  where reading_positions.story_id = removed_story.id and removed_chapter.id = reading_positions.chapter_id
    and kept_chapter.story_id = kept_story.id and kept_chapter.position = removed_chapter.position
    and kept_chapter.deleted_at is null
    and not exists (select 1 from public.reading_positions as mine
      where mine.user_id = reading_positions.user_id and mine.chapter_id = kept_chapter.id);
  get diagnostics counted = row_count; moved := moved || jsonb_build_object('reading_places', counted);
  update public.chapter_likes set chapter_id = kept_chapter.id
  from public.chapters as removed_chapter, public.chapters as kept_chapter
  where removed_chapter.story_id = removed_story.id and chapter_likes.chapter_id = removed_chapter.id
    and kept_chapter.story_id = kept_story.id and kept_chapter.position = removed_chapter.position
    and kept_chapter.deleted_at is null
    and not exists (select 1 from public.chapter_likes as mine
      where mine.user_id = chapter_likes.user_id and mine.chapter_id = kept_chapter.id);
  get diagnostics counted = row_count; moved := moved || jsonb_build_object('chapter_likes', counted);
  update public.comments set chapter_id = kept_chapter.id
  from public.chapters as removed_chapter, public.chapters as kept_chapter
  where removed_chapter.story_id = removed_story.id and comments.chapter_id = removed_chapter.id
    and kept_chapter.story_id = kept_story.id and kept_chapter.position = removed_chapter.position
    and kept_chapter.deleted_at is null;
  get diagnostics counted = row_count; moved := moved || jsonb_build_object('comments', counted);
  -- Step 9: deleted as Step 1c deletes a second copy.
  update public.stories set deleted_at = now() where stories.id = removed_story.id;
  update public.chapters set deleted_at = now()
  where chapters.story_id = removed_story.id and chapters.deleted_at is null;
  get diagnostics changed = row_count;
  delete from public.classic_works where classic_works.story_id = removed_story.id;
  insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, after_values)
  values (owner_id, 'classics.deleted', 'stories', removed_story.id::text, classics_id,
    'Wrong copy deleted, kept ' || keep_slug || ': ' || (order_given ->> 'reason'),
    jsonb_build_object('moved_to', kept_story.id, 'moved', moved));
  return remove_slug || ': deleted (' || changed || ' chapters), readers moved to ' || keep_slug || ' ' || moved::text;
end;
$bycopy$;

create or replace function pg_temp.copy_by_address(order_given jsonb) returns text
language plpgsql as $byanswer$
declare
  answer text := pg_temp.copy_by_address_answer(order_given);
begin
  if answer like '%: NOT %' then
    raise exception 'copy_by_address refused: %', answer;
  end if;
  raise notice 'copy_by_address: %', answer;
  return answer;
end;
$byanswer$;

-- A translation whose translator can't be told, deleted by its address (UNCLEAR-TRANSLATOR,
-- the coordinator, 27 Dec 2026; scripts/classics/status/unclear-translator-52.tsv): a pack line
-- {"unclear_translator": {"slug": "<address>" or "source_url": "<its exact source>", "id": "<pack id>", "title": "<its title>",
--   "language": "<code>", "all_countries": ["AD", ...], "reason": "..."}}
-- deletes the book only when all of these hold: the address holds a classic with that exact title
-- and language; it is hidden in every country the line lists (the builder sends the library's
-- whole country list); no member has it on a shelf, a reading list or a follow, has liked it or one
-- of its chapters, has a reading place in it, has thanked, opened it in a class, made a quote card
-- or commented on it; and it has no moderation case and no copied-work note (Quinn, 27 Dec 2026).
-- The audit row keeps the whole classic_works row in before_values, so it can be put back. A refusal names the
-- book only, never a member. It is deleted as Step 1c deletes a book, with an audit row, and a
-- second run answers "already deleted". A refusal stops the part (one transaction), as
-- copy_by_address does. The builder allows at most 20 such lines in a pack.
create or replace function pg_temp.unclear_translator_answer(order_given jsonb) returns text
language plpgsql as $unclear$
declare
  owner_id uuid;
  target public.stories;
  countries text[];
  removed integer;
  saved_row jsonb;
  matches integer;
begin
  if (order_given ->> 'slug' is null) = (order_given ->> 'source_url' is null)
     or order_given ->> 'title' is null or order_given ->> 'language' is null
     or jsonb_typeof(order_given -> 'all_countries') is distinct from 'array'
     or btrim(coalesce(order_given ->> 'reason', '')) = '' then
    raise exception 'unclear_translator needs slug or source_url (one of them), title, language, all_countries and reason';
  end if;
  countries := array(select jsonb_array_elements_text(order_given -> 'all_countries'));
  if cardinality(countries) < 249 then
    raise exception 'unclear_translator needs the whole country list, not % codes', cardinality(countries);
  end if;
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if owner_id is null then
    raise exception 'No owner account was found in staff_roles; give your account the owner role first.';
  end if;
  if order_given ->> 'slug' is not null then
    select * into target from public.stories where stories.slug = order_given ->> 'slug' and stories.deleted_at is null;
    if target.id is null then
      if exists (select 1 from public.stories where stories.slug = order_given ->> 'slug' and stories.deleted_at is not null) then
        return 'already deleted';
      end if;
      return 'NOT deleted, no story has this address';
    end if;
  else
    -- A book hidden in every country has no public address: it is found by its exact source
    -- (classic_works.source_url), title and language, and exactly one live classic must match
    -- (UNCLEAR-TRANSLATOR, 27 Dec 2026). A deleted book has no classic_works row any more, so a
    -- second run finds none and answers by the audit row it wrote.
    select count(*) into matches from public.stories join public.classic_works on classic_works.story_id = stories.id
    where classic_works.source_url = order_given ->> 'source_url' and stories.title = order_given ->> 'title'
      and stories.language_code = order_given ->> 'language' and stories.deleted_at is null;
    if matches = 0 then
      if exists (select 1 from public.audit_log where audit_log.action = 'classics.deleted'
                 and audit_log.before_values #>> '{classic_works,source_url}' = order_given ->> 'source_url'
                 and audit_log.after_values ->> 'title' = order_given ->> 'title') then
        return 'already deleted';
      end if;
      return 'NOT deleted, no live classic has this source, title and language';
    end if;
    if matches > 1 then
      return 'NOT deleted, ' || matches || ' live classics have this source, title and language';
    end if;
    select stories.* into target from public.stories join public.classic_works on classic_works.story_id = stories.id
    where classic_works.source_url = order_given ->> 'source_url' and stories.title = order_given ->> 'title'
      and stories.language_code = order_given ->> 'language' and stories.deleted_at is null;
  end if;
  if not exists (select 1 from public.classic_works where classic_works.story_id = target.id) then
    return 'NOT deleted, it is not a classic';
  end if;
  if target.title is distinct from order_given ->> 'title' then
    return 'NOT deleted, its title is "' || target.title || '"';
  end if;
  if target.language_code is distinct from order_given ->> 'language' then
    return 'NOT deleted, its language is ' || coalesce(target.language_code, 'empty');
  end if;
  if exists (select 1 from public.stories as editions
             where editions.edition_of_story_id = target.id and editions.deleted_at is null) then
    return 'NOT deleted, it has other editions';
  end if;
  if not (coalesce(target.hidden_in_countries, '{}') @> countries) then
    return 'NOT deleted, it is not hidden in every country';
  end if;
  if exists (select 1 from public.library_entries where library_entries.story_id = target.id)
     or exists (select 1 from public.reading_list_stories where reading_list_stories.story_id = target.id)
     or exists (select 1 from public.follows_stories where follows_stories.story_id = target.id)
     or exists (select 1 from public.story_likes where story_likes.story_id = target.id)
     or exists (select 1 from public.reading_positions where reading_positions.story_id = target.id)
     or exists (select 1 from public.chapter_likes join public.chapters on chapters.id = chapter_likes.chapter_id
                where chapters.story_id = target.id)
     or exists (select 1 from public.comments join public.chapters on chapters.id = comments.chapter_id
                where chapters.story_id = target.id)
     or exists (select 1 from public.finished_thanks where finished_thanks.story_id = target.id)
     or exists (select 1 from public.class_chapter_opens join public.chapters on chapters.id = class_chapter_opens.chapter_id
                where chapters.story_id = target.id)
     or exists (select 1 from public.quote_cards join public.chapters on chapters.id = quote_cards.chapter_id
                where chapters.story_id = target.id) then
    return 'NOT deleted, a member has saved, followed, liked, read, thanked, quoted or commented on it';
  end if;
  -- Quinn, 27 Dec 2026: a book with a moderation case (on it or one of its chapters) or a copied-work
  -- note stays too.
  if exists (select 1 from public.cases where (cases.item_type = 'story' and cases.item_id = target.id)
               or (cases.item_type = 'chapter' and cases.item_id in (select chapters.id from public.chapters
                   where chapters.story_id = target.id)))
     or exists (select 1 from public.copied_work_notes where copied_work_notes.story_id = target.id) then
    return 'NOT deleted, it has a moderation case or a copied-work note';
  end if;
  -- Quinn, 27 Dec 2026: the whole classic_works row goes into before_values first, so the book can be
  -- put back until the nightly purge erases it (content_purge_days, 30 days).
  select to_jsonb(classic_works) into saved_row from public.classic_works where classic_works.story_id = target.id;
  update public.stories set deleted_at = now() where stories.id = target.id;
  update public.chapters set deleted_at = now()
  where chapters.story_id = target.id and chapters.deleted_at is null;
  get diagnostics removed = row_count;
  delete from public.classic_works where classic_works.story_id = target.id;
  insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
  values (owner_id, 'classics.deleted', 'stories', target.id::text, public.classics_account_id(),
    'Translation with an unclear translator deleted (hidden in every country, no member data): '
      || (order_given ->> 'reason'),
    jsonb_build_object('classic_works', saved_row),
    jsonb_build_object('slug', target.slug, 'id', order_given ->> 'id', 'title', order_given ->> 'title',
      'source_url', saved_row ->> 'source_url'));
  return 'deleted (' || removed || ' chapters)';
end;
$unclear$;

create or replace function pg_temp.unclear_translator(order_given jsonb) returns text
language plpgsql as $unclearanswer$
declare
  answer text := coalesce(order_given ->> 'slug', order_given ->> 'id', order_given ->> 'source_url') || ' (' || coalesce(order_given ->> 'title', '') || '): '
    || pg_temp.unclear_translator_answer(order_given);
begin
  if answer like '%: NOT %' then
    raise exception 'unclear_translator refused: %', answer;
  end if;
  raise notice 'unclear_translator: %', answer;
  return answer;
end;
$unclearanswer$;

-- OPEN-LICENCE-SHOW (27 Dec 2026, after S1-E5-40): a translation hidden everywhere because its
-- translator's rights were unclear, now shown because the translator gave it under an open license.
-- Found by its exact source (classic_works.source_url), title and language; exactly one live classic
-- must match. Only a CC BY, CC BY-SA or CC0 link from creativecommons.org (no NC, no ND); BY and BY-SA
-- need the translator's name as the source writes it. One update sets translator, rights and link
-- together (classic_works_open_licence_has_link), the countries become the order's list (from the
-- author table), and "new_title" may correct the title and the chapter of the same title. Rating and
-- blurb stay. The audit row keeps the values before and after; a second run answers "already shown".
create or replace function pg_temp.open_licence_show_answer(order_given jsonb) returns text
language plpgsql as $olshow$
declare
  owner_id uuid;
  target public.stories;
  matches integer;
  licence text := btrim(coalesce(order_given ->> 'licence_url', ''));
  translator text := nullif(btrim(coalesce(order_given ->> 'translator_name', '')), '');
  countries text[];
  new_title text := nullif(btrim(coalesce(order_given ->> 'new_title', '')), '');
  before_row jsonb;
  before_hidden text[];
begin
  if order_given ->> 'source_url' is null or order_given ->> 'title' is null or order_given ->> 'language' is null
     or jsonb_typeof(order_given -> 'countries') is distinct from 'array'
     or btrim(coalesce(order_given ->> 'reason', '')) = '' then
    raise exception 'open_licence_show needs source_url, title, language, licence_url, countries (a list, may be empty) and reason';
  end if;
  if licence !~ '^https://creativecommons\.org/licenses/(by|by-sa)/[1-4]\.[0-9]/([a-z]{2}/)?$'
     and licence <> 'https://creativecommons.org/publicdomain/zero/1.0/' then
    return 'NOT shown, the license link is not CC BY, CC BY-SA or CC0 from creativecommons.org: ' || licence;
  end if;
  if translator is null and licence <> 'https://creativecommons.org/publicdomain/zero/1.0/' then
    return 'NOT shown, CC BY and CC BY-SA need the translator''s name';
  end if;
  countries := array(select jsonb_array_elements_text(order_given -> 'countries'));
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if owner_id is null then
    raise exception 'No owner account was found in staff_roles; give your account the owner role first.';
  end if;
  select count(*) into matches from public.stories join public.classic_works on classic_works.story_id = stories.id
  where classic_works.source_url = order_given ->> 'source_url'
    and stories.title in (order_given ->> 'title', coalesce(new_title, order_given ->> 'title'))
    and stories.language_code = order_given ->> 'language' and stories.deleted_at is null;
  if matches <> 1 then
    return 'NOT shown, ' || matches || ' live classics have this source, title and language';
  end if;
  select stories.* into target from public.stories join public.classic_works on classic_works.story_id = stories.id
  where classic_works.source_url = order_given ->> 'source_url'
    and stories.title in (order_given ->> 'title', coalesce(new_title, order_given ->> 'title'))
    and stories.language_code = order_given ->> 'language' and stories.deleted_at is null;
  select to_jsonb(classic_works) into before_row from public.classic_works where classic_works.story_id = target.id;
  before_hidden := coalesce(target.hidden_in_countries, '{}');
  if before_row ->> 'translation_rights' = 'open_licence' and before_row ->> 'translation_licence_url' = licence
     and before_row ->> 'translator_name' is not distinct from translator
     and target.title = coalesce(new_title, order_given ->> 'title')
     and before_hidden @> countries and countries @> before_hidden
     and (order_given ->> 'blurb_to' is null or target.blurb is distinct from order_given ->> 'blurb_from')
     and (order_given ->> 'chapter_title_to' is null or not exists (select 1 from public.chapters
          where chapters.story_id = target.id and chapters.deleted_at is null
            and order_given ->> 'chapter_title_from' in (chapters.draft_title, chapters.published_title))) then
    return 'already shown';
  end if;
  update public.classic_works set translator_name = translator, translator_died_year = null,
    translation_rights = 'open_licence', translation_licence_url = licence
  where classic_works.story_id = target.id;
  update public.stories set hidden_in_countries = countries,
    title = coalesce(new_title, stories.title)
  where stories.id = target.id;
  -- "chapter_title_from"/"chapter_title_to" and "blurb_from"/"blurb_to": changed only while they still
  -- read exactly "from" (coordinator, 27 Dec 2026: ਗਾਉਣ ਵਾਲੀ ਕੁੜੀ had an English blurb and chapter title).
  if order_given ->> 'chapter_title_to' is not null then
    update public.chapters set
      draft_title = case when chapters.draft_title = order_given ->> 'chapter_title_from' then order_given ->> 'chapter_title_to' else chapters.draft_title end,
      published_title = case when chapters.published_title = order_given ->> 'chapter_title_from' then order_given ->> 'chapter_title_to' else chapters.published_title end
    where chapters.story_id = target.id and order_given ->> 'chapter_title_from' in (chapters.draft_title, chapters.published_title)
      and chapters.deleted_at is null;
  end if;
  if order_given ->> 'blurb_to' is not null then
    update public.stories set blurb = order_given ->> 'blurb_to'
    where stories.id = target.id and stories.blurb = order_given ->> 'blurb_from';
  end if;
  if new_title is not null then
    update public.chapters set draft_title = case when chapters.draft_title = order_given ->> 'title' then new_title else chapters.draft_title end,
      published_title = case when chapters.published_title = order_given ->> 'title' then new_title else chapters.published_title end
    where chapters.story_id = target.id and order_given ->> 'title' in (chapters.draft_title, chapters.published_title)
      and chapters.deleted_at is null;
  end if;
  insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
  values (owner_id, 'classics.work_saved', 'stories', target.id::text, public.classics_account_id(),
    'Translation under an open license shown with its translator and license (S1-E5-40): ' || (order_given ->> 'reason'),
    jsonb_build_object('classic_works', before_row, 'hidden_in_countries', to_jsonb(before_hidden), 'title', target.title, 'blurb', target.blurb),
    jsonb_build_object('classic_works', (select to_jsonb(classic_works) from public.classic_works where classic_works.story_id = target.id),
      'hidden_in_countries', to_jsonb(countries), 'title', coalesce(new_title, target.title),
      'blurb', (select stories.blurb from public.stories where stories.id = target.id)));
  return 'shown (' || coalesce(translator, 'no translator') || ', ' || licence || ', hidden in ' || cardinality(countries) || ' countries)';
end;
$olshow$;

create or replace function pg_temp.open_licence_show(order_given jsonb) returns text
language plpgsql as $olshowanswer$
declare
  answer text := coalesce(order_given ->> 'id', order_given ->> 'source_url') || ' (' || coalesce(order_given ->> 'title', '') || '): '
    || pg_temp.open_licence_show_answer(order_given);
begin
  if answer like '%: NOT %' then
    raise exception 'open_licence_show refused: %', answer;
  end if;
  raise notice 'open_licence_show: %', answer;
  return answer;
end;
$olshowanswer$;

-- A loaded classic's rating, corrected by its web address (23 Dec 2026): the loader keeps a loaded
-- book's settings, so a pack line names the book and both ratings:
-- {"rating_by_address": {"slug": "<address>", "title": "<its title>", "from": "16_plus", "to": "13_plus",
--   "reason": "..."}}
-- It changes the rating only when the address holds a live classic with that exact title and the
-- "from" rating, and writes an audit row; a second run answers "already". A refusal stops the part.
create or replace function pg_temp.rating_by_address(order_given jsonb) returns text
language plpgsql as $byrating$
declare
  owner_id uuid;
  target public.stories;
  answer text;
begin
  if order_given ->> 'slug' is null or order_given ->> 'title' is null or order_given ->> 'from' is null
     or order_given ->> 'to' is null or btrim(coalesce(order_given ->> 'reason', '')) = '' then
    raise exception 'rating_by_address needs slug, title, from, to and reason';
  end if;
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  select * into target from public.stories where stories.slug = order_given ->> 'slug' and stories.deleted_at is null;
  if target.id is null then
    answer := 'NOT changed, no live story has this address';
  elsif not exists (select 1 from public.classic_works where classic_works.story_id = target.id) then
    answer := 'NOT changed, it is not a classic';
  elsif target.title is distinct from order_given ->> 'title' then
    answer := 'NOT changed, its title is "' || target.title || '"';
  elsif target.rating::text = order_given ->> 'to' then
    answer := 'already ' || (order_given ->> 'to');
  elsif target.rating::text is distinct from order_given ->> 'from' then
    answer := 'NOT changed, its rating is ' || target.rating::text || ', not ' || (order_given ->> 'from');
  else
    update public.stories set rating = (order_given ->> 'to')::public.story_rating where stories.id = target.id;
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
    values (owner_id, 'classics.work_saved', 'stories', target.id::text, public.classics_account_id(),
      'Rating corrected: ' || (order_given ->> 'reason'),
      jsonb_build_object('rating', order_given ->> 'from'), jsonb_build_object('rating', order_given ->> 'to'));
    answer := 'rating ' || (order_given ->> 'from') || ' -> ' || (order_given ->> 'to');
  end if;
  answer := (order_given ->> 'slug') || ': ' || answer;
  if answer like '%: NOT %' then
    raise exception 'rating_by_address refused: %', answer;
  end if;
  raise notice 'rating_by_address: %', answer;
  return answer;
end;
$byrating$;

-- A loaded classic's chapter titles, corrected by its web address (CHAPTER-TITLE-BY-ADDRESS,
-- coordinator 27 Dec 2026 06:40 UTC): one pack line names the book and, per chapter number, the
-- live title and the new one:
-- {"chapter_title_by_address": {"slug": "<address>", "title": "<book title>", "language": "<code>",
--   "chapters": [{"number": 1, "from": "Text", "to": "<the work's title>"}], "reason": "..."}}
-- Guards: the address must hold a live classic of the library account with that exact title and
-- language, or the whole line is refused. Each chapter row changes only draft_title and
-- published_title, only where the live published title equals "from" exactly; a title that already
-- equals "to" answers "already right"; any other row is refused, printed, and the rest go on.
-- Nothing else is touched: body, number, status, word counts, dates, the address. No trigger on
-- public.chapters sends a notification on a title change (keep_chapter_autosave acts only for the
-- writer's own signed-in saves; link_card_mark_chapter_change only marks the share card for a
-- refresh; set_updated_at stamps updated_at). The text's fingerprint (md5 of every chapter's
-- number, status, bodies and word counts) is checked before and after inside the transaction.
-- One audit row per book.
create or replace function pg_temp.chapter_title_by_address(order_given jsonb) returns text
language plpgsql as $bytitle$
declare
  owner_id uuid;
  target public.stories;
  row_given jsonb;
  live record;
  fingerprint_before text;
  fingerprint_after text;
  changed jsonb := '[]'::jsonb;
  already int := 0;
  refused text := '';
  new_title text;
begin
  if (order_given ->> 'slug' is null and order_given ->> 'author' is null)
     or order_given ->> 'title' is null or order_given ->> 'language' is null
     or jsonb_typeof(order_given -> 'chapters') is distinct from 'array'
     or jsonb_array_length(order_given -> 'chapters') = 0
     or btrim(coalesce(order_given ->> 'reason', '')) = '' then
    raise exception 'chapter_title_by_address needs slug (or author), title, language, chapters [{number, from, to}] and reason';
  end if;
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if order_given ->> 'slug' is not null then
    select * into target from public.stories where stories.slug = order_given ->> 'slug' and stories.deleted_at is null;
  else
    -- Without an address (a 16+ book a signed-out check can't see; coordinator, 1 Jan 2027) the book is found
    -- by title, author, language and translator, as a whole row is; every guard below still applies.
    select * into target from public.stories where stories.id = pg_temp.find_classic(order_given, array[order_given ->> 'title']);
    order_given := order_given || jsonb_build_object('slug', target.slug);
  end if;
  if target.id is null then
    raise exception 'chapter_title_by_address refused: %: no live story has this address', order_given ->> 'slug';
  elsif target.user_id is distinct from public.classics_account_id()
        or not exists (select 1 from public.classic_works where classic_works.story_id = target.id) then
    raise exception 'chapter_title_by_address refused: %: not a classic of the library account', order_given ->> 'slug';
  elsif target.title is distinct from order_given ->> 'title' then
    raise exception 'chapter_title_by_address refused: %: its title is "%"', order_given ->> 'slug', target.title;
  elsif target.language_code is distinct from order_given ->> 'language' then
    raise exception 'chapter_title_by_address refused: %: its language is %', order_given ->> 'slug', target.language_code;
  end if;
  select md5(coalesce(string_agg(concat_ws('|', c.position, c.status, md5(coalesce(c.published_body, '')),
           md5(coalesce(c.draft_body, '')), c.word_count, c.published_word_count, c.deleted_at,
           c.first_published_at, c.last_published_at), '#' order by c.id), ''))
    into fingerprint_before from public.chapters c where c.story_id = target.id;
  for row_given in select * from jsonb_array_elements(order_given -> 'chapters') loop
    new_title := row_given ->> 'to';
    if (row_given ->> 'number') is null or (row_given ->> 'from') is null or new_title is null
       or char_length(btrim(new_title)) = 0 or char_length(new_title) > 200 or new_title <> btrim(new_title) then
      refused := refused || format(' [%s: needs number, from and a "to" of 1 to 200 signs]', row_given ->> 'number');
      continue;
    end if;
    select c.id, c.published_title, c.draft_title into live from public.chapters c
    where c.story_id = target.id and c.position = (row_given ->> 'number')::int and c.deleted_at is null;
    if live.id is null then
      refused := refused || format(' [%s: no live chapter has this number]', row_given ->> 'number');
    elsif live.published_title = new_title and live.draft_title is not distinct from new_title then
      already := already + 1;
    elsif live.published_title is distinct from row_given ->> 'from' then
      refused := refused || format(' [%s: its title is "%s", not "%s"]', row_given ->> 'number', live.published_title, row_given ->> 'from');
    else
      update public.chapters set draft_title = new_title, published_title = new_title where chapters.id = live.id;
      changed := changed || jsonb_build_array(jsonb_build_object('number', (row_given ->> 'number')::int,
        'from', row_given ->> 'from', 'to', new_title));
    end if;
  end loop;
  select md5(coalesce(string_agg(concat_ws('|', c.position, c.status, md5(coalesce(c.published_body, '')),
           md5(coalesce(c.draft_body, '')), c.word_count, c.published_word_count, c.deleted_at,
           c.first_published_at, c.last_published_at), '#' order by c.id), ''))
    into fingerprint_after from public.chapters c where c.story_id = target.id;
  if fingerprint_after is distinct from fingerprint_before then
    raise exception 'chapter_title_by_address: %: the text changed, nothing is kept', order_given ->> 'slug';
  end if;
  if jsonb_array_length(changed) > 0 then
    insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
    values (owner_id, 'classics.work_saved', 'stories', target.id::text, public.classics_account_id(),
      'Chapter titles corrected: ' || (order_given ->> 'reason'),
      jsonb_build_object('chapters', (select jsonb_agg(jsonb_build_object('number', x -> 'number', 'title', x -> 'from')) from jsonb_array_elements(changed) x)),
      jsonb_build_object('chapters', (select jsonb_agg(jsonb_build_object('number', x -> 'number', 'title', x -> 'to')) from jsonb_array_elements(changed) x)));
  end if;
  if refused <> '' then
    raise warning 'chapter_title_by_address: %: refused rows:%', order_given ->> 'slug', refused;
  end if;
  raise notice 'chapter_title_by_address: %: % changed, % already right%', order_given ->> 'slug',
    jsonb_array_length(changed), already, case when refused <> '' then ', refused:' || refused else '' end;
  return format('%s: %s changed, %s already right%s', order_given ->> 'slug', jsonb_array_length(changed), already,
    case when refused <> '' then ', refused:' || refused else '' end);
end;
$bytitle$;

-- A loaded classic's own title, corrected by its web address (TITLE-BY-ADDRESS, coordinator
-- 28 Dec 2026 13:29 UTC): for twin pages that share title, author and language, where
-- find_classic would take the oldest page. One pack line names one book:
-- {"title_by_address": {"slug": "<address>", "title": "<live title>", "author": "<live author>",
--   "language": "<code>", "to": "<new title>", "reason": "..."}}
-- Guards: exactly one live story has the address; it is a classic of the library account; its live
-- title, author and language equal the line's, or the whole line is refused. A title that already
-- equals "to" answers "already right" (a second run changes nothing). Only stories.title changes:
-- the address, blurb, chapters and settings stay. One audit row.
create or replace function pg_temp.title_by_address(order_given jsonb) returns text
language plpgsql as $bybooktitle$
declare
  owner_id uuid;
  target public.stories;
  live_author text;
  matches int;
  new_title text := order_given ->> 'to';
begin
  if order_given ->> 'slug' is null or order_given ->> 'title' is null or order_given ->> 'author' is null
     or order_given ->> 'language' is null or new_title is null
     or char_length(btrim(new_title)) = 0 or char_length(new_title) > 300 or new_title <> btrim(new_title)
     or btrim(coalesce(order_given ->> 'reason', '')) = '' then
    raise exception 'title_by_address needs slug, title, author, language, to (1 to 300 signs) and reason';
  end if;
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  select count(*) into matches from public.stories where stories.slug = order_given ->> 'slug' and stories.deleted_at is null;
  if matches = 0 then
    raise exception 'title_by_address refused: %: no live story has this address', order_given ->> 'slug';
  elsif matches > 1 then
    raise exception 'title_by_address refused: %: % live stories have this address', order_given ->> 'slug', matches;
  end if;
  select * into target from public.stories where stories.slug = order_given ->> 'slug' and stories.deleted_at is null;
  select classic_authors.name into live_author from public.classic_authors where classic_authors.id = target.classic_author_id;
  if target.user_id is distinct from public.classics_account_id()
     or not exists (select 1 from public.classic_works where classic_works.story_id = target.id) then
    raise exception 'title_by_address refused: %: not a classic of the library account', order_given ->> 'slug';
  elsif target.language_code is distinct from order_given ->> 'language' then
    raise exception 'title_by_address refused: %: its language is %', order_given ->> 'slug', target.language_code;
  elsif live_author is distinct from order_given ->> 'author' then
    raise exception 'title_by_address refused: %: its author is "%"', order_given ->> 'slug', live_author;
  elsif target.title = new_title then
    raise notice 'title_by_address: %: already right', order_given ->> 'slug';
    return format('%s: already right', order_given ->> 'slug');
  elsif target.title is distinct from order_given ->> 'title' then
    raise exception 'title_by_address refused: %: its title is "%"', order_given ->> 'slug', target.title;
  end if;
  update public.stories set title = new_title where stories.id = target.id;
  insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
  values (owner_id, 'classics.work_saved', 'stories', target.id::text, public.classics_account_id(),
    'Title corrected by address: ' || (order_given ->> 'reason'),
    jsonb_build_object('title', target.title), jsonb_build_object('title', new_title));
  raise notice 'title_by_address: %: changed', order_given ->> 'slug';
  return format('%s: changed', order_given ->> 'slug');
end;
$bybooktitle$;

-- A loaded classic's first-publication year emptied by its web address (CLEAR-FIRST-PUBLISHED,
-- coordinator 28 Dec 2026 02:35 UTC; decyears A): for a year that is only the year a web file was made
-- (a "Source edition" before 1931 proves the old printing). One pack line names one book:
-- {"clear_first_published": {"slug": "<address>", "id": "<pack id>", "title": "<book title>",
--   "language": "<code>", "was": <year>, "reason": "..."}}
-- Guards: the address must hold a live classic of the library account with that exact title and
-- language, or the whole part stops (an unknown address raises). The year is emptied only while
-- classic_works.first_published_year still equals "was"; an empty year answers "already empty"; any
-- other year is kept and answered "kept". Only classic_works.first_published_year changes; the
-- trigger classic_works_copy_first_published_year copies the empty year onto stories (set_updated_at
-- stamps stories.updated_at). Body, chapters, source, translator, hidden countries and the address are
-- not touched. One audit row per book, inside the part's transaction.
create or replace function pg_temp.clear_first_published(order_given jsonb) returns text
language plpgsql as $clearyear$
declare
  owner_id uuid;
  target public.stories;
  year_now integer;
  year_was integer;
begin
  if order_given ->> 'slug' is null or order_given ->> 'id' is null or order_given ->> 'title' is null
     or order_given ->> 'language' is null or jsonb_typeof(order_given -> 'was') is distinct from 'number'
     or btrim(coalesce(order_given ->> 'reason', '')) = '' then
    raise exception 'clear_first_published needs slug, id, title, language, was (a year) and reason';
  end if;
  year_was := (order_given ->> 'was')::integer;
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  select * into target from public.stories where stories.slug = order_given ->> 'slug' and stories.deleted_at is null;
  if target.id is null then
    raise exception 'clear_first_published refused: %: no live story has this address', order_given ->> 'slug';
  elsif target.user_id is distinct from public.classics_account_id()
        or not exists (select 1 from public.classic_works where classic_works.story_id = target.id) then
    raise exception 'clear_first_published refused: %: not a classic of the library account', order_given ->> 'slug';
  elsif target.title is distinct from order_given ->> 'title' then
    raise exception 'clear_first_published refused: %: its title is "%"', order_given ->> 'slug', target.title;
  elsif target.language_code is distinct from order_given ->> 'language' then
    raise exception 'clear_first_published refused: %: its language is %', order_given ->> 'slug', target.language_code;
  end if;
  select classic_works.first_published_year into year_now from public.classic_works
  where classic_works.story_id = target.id;
  if year_now is null then
    raise notice 'clear_first_published: %: already empty', order_given ->> 'slug';
    return format('%s: already empty', order_given ->> 'slug');
  elsif year_now is distinct from year_was then
    raise warning 'clear_first_published: %: kept: its year is %, not %', order_given ->> 'slug', year_now, year_was;
    return format('%s: kept: its year is %s, not %s', order_given ->> 'slug', year_now, year_was);
  end if;
  update public.classic_works set first_published_year = null
  where classic_works.story_id = target.id and classic_works.first_published_year = year_was;
  -- A second language takes its year from its first language (stories_edition_rules, Quinn 28 Dec
  -- 2026): if the page still shows a year, the whole part stops and nothing is saved.
  if (select stories.first_published_year from public.stories where stories.id = target.id) is not null then
    raise exception 'clear_first_published refused: %: the page still shows the year % (a second language takes the year of its first language)',
      order_given ->> 'slug', (select stories.first_published_year from public.stories where stories.id = target.id);
  end if;
  insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
  values (owner_id, 'classics.work_saved', 'stories', target.id::text, public.classics_account_id(),
    'First-publication year emptied (' || (order_given ->> 'id') || '): ' || (order_given ->> 'reason'),
    jsonb_build_object('first_published_year', year_was), jsonb_build_object('first_published_year', null));
  raise notice 'clear_first_published: %: % emptied', order_given ->> 'slug', year_was;
  return format('%s: %s emptied', order_given ->> 'slug', year_was);
end;
$clearyear$;

-- A loaded classic's first-publication year set by its web address (FIRST-PUBLISHED-BY-ADDRESS,
-- coordinator 1 Jan 2027): for a year that is the year of a later copy, when the source page proves
-- the first printing. One pack line names one book:
-- {"first_published_by_address": {"slug": "<address>", "id": "<pack id>", "title": "<book title>",
--   "language": "<code>", "was": <year>, "to": <year>, "reason": "..."}}
-- Guards: the address must hold a live classic of the library account with that exact title and
-- language, and "to" must be a whole number from -3000 to this year, or the whole part stops. The year
-- changes only while classic_works.first_published_year still equals "was"; any other year is kept and
-- answered "kept"; a year that already equals "to" answers "already set". Only
-- classic_works.first_published_year changes (the trigger classic_works_copy_first_published_year
-- copies it onto stories); text, chapters, source, translator, countries and the address are not
-- touched. If the page does not show "to" afterwards, the whole part stops. Nothing about countries is
-- worked out here: the answer only says whether classic_free_markets gives another answer with the new
-- year ("markets change"), so the list can be read before a load. One audit row per book.
create or replace function pg_temp.first_published_by_address(order_given jsonb) returns text
language plpgsql as $setyear$
declare
  owner_id uuid;
  target public.stories;
  year_now integer;
  year_was integer;
  year_to integer;
  author_died integer;
  translator_died integer;
  markets_before jsonb;
  markets_after jsonb;
  today date := (now() at time zone 'Europe/Bucharest')::date;
begin
  if order_given ->> 'slug' is null or order_given ->> 'id' is null or order_given ->> 'title' is null
     or order_given ->> 'language' is null or jsonb_typeof(order_given -> 'was') is distinct from 'number'
     or jsonb_typeof(order_given -> 'to') is distinct from 'number'
     or btrim(coalesce(order_given ->> 'reason', '')) = '' then
    raise exception 'first_published_by_address needs slug, id, title, language, was and to (years) and reason';
  end if;
  if (order_given ->> 'was') !~ '^-?[0-9]+$' or (order_given ->> 'to') !~ '^-?[0-9]+$' then
    raise exception 'first_published_by_address refused: %: was and to must be whole numbers', order_given ->> 'slug';
  end if;
  year_was := (order_given ->> 'was')::integer;
  year_to := (order_given ->> 'to')::integer;
  if year_to < -3000 or year_to > extract(year from today)::integer then
    raise exception 'first_published_by_address refused: %: the year % is not from -3000 to this year', order_given ->> 'slug', year_to;
  end if;
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  select * into target from public.stories where stories.slug = order_given ->> 'slug' and stories.deleted_at is null;
  if target.id is null then
    raise exception 'first_published_by_address refused: %: no live story has this address', order_given ->> 'slug';
  elsif target.user_id is distinct from public.classics_account_id()
        or not exists (select 1 from public.classic_works where classic_works.story_id = target.id) then
    raise exception 'first_published_by_address refused: %: not a classic of the library account', order_given ->> 'slug';
  elsif target.title is distinct from order_given ->> 'title' then
    raise exception 'first_published_by_address refused: %: its title is "%"', order_given ->> 'slug', target.title;
  elsif target.language_code is distinct from order_given ->> 'language' then
    raise exception 'first_published_by_address refused: %: its language is %', order_given ->> 'slug', target.language_code;
  end if;
  select classic_works.first_published_year,
         case when classic_works.translation_rights in ('signed_licence', 'made_for_platform') then null
              else classic_works.translator_died_year end
    into year_now, translator_died
  from public.classic_works where classic_works.story_id = target.id;
  if year_now is not distinct from year_to then
    raise notice 'first_published_by_address: %: already set to %', order_given ->> 'slug', year_to;
    return format('%s: already set to %s', order_given ->> 'slug', year_to);
  elsif year_now is distinct from year_was then
    raise warning 'first_published_by_address: %: kept: its year is %, not %', order_given ->> 'slug', year_now, year_was;
    return format('%s: kept: its year is %s, not %s', order_given ->> 'slug', coalesce(year_now::text, 'empty'), year_was);
  end if;
  -- What classic_free_markets answers with the old and the new year, only to report it.
  select classic_authors.died_year into author_died from public.classic_authors
  where classic_authors.id = target.classic_author_id;
  markets_before := public.classic_free_markets(author_died, translator_died, year_was, today);
  markets_after := public.classic_free_markets(author_died, translator_died, year_to, today);
  update public.classic_works set first_published_year = year_to
  where classic_works.story_id = target.id and classic_works.first_published_year = year_was;
  -- A second language takes its year from its first language: if the page does not show the new year,
  -- the whole part stops and nothing is saved.
  if (select stories.first_published_year from public.stories where stories.id = target.id) is distinct from year_to then
    raise exception 'first_published_by_address refused: %: the page shows the year %, not % (a second language takes the year of its first language)',
      order_given ->> 'slug', (select stories.first_published_year from public.stories where stories.id = target.id), year_to;
  end if;
  insert into public.audit_log (user_id, action, target_type, target_id, target_user_id, reason, before_values, after_values)
  values (owner_id, 'classics.work_saved', 'stories', target.id::text, public.classics_account_id(),
    'First-publication year set (' || (order_given ->> 'id') || '): ' || (order_given ->> 'reason'),
    jsonb_build_object('first_published_year', year_was), jsonb_build_object('first_published_year', year_to));
  if markets_before is distinct from markets_after then
    raise warning 'first_published_by_address: %: % set to %; markets change: % to %',
      order_given ->> 'slug', year_was, year_to, markets_before, markets_after;
    return format('%s: %s set to %s; markets change: %s to %s', order_given ->> 'slug', year_was, year_to, markets_before, markets_after);
  end if;
  raise notice 'first_published_by_address: %: % set to %', order_given ->> 'slug', year_was, year_to;
  return format('%s: %s set to %s', order_given ->> 'slug', year_was, year_to);
end;
$setyear$;
