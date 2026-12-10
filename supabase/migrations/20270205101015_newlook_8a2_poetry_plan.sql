-- NEWLOOK-8a-2: the plan of a book of poems (board E38, "Story Atlas: a book of poems").
--
-- Board E38 shows a poetry book's At a glance: the plan's areas chosen by the category ("Notes and
-- Order of poems" for poetry, the right column's "What a plan starts with"), a link that adds the
-- areas a category leaves out ("Add Characters and Relationships"), a target counted in poems,
-- lines or words ("8 of 30 · 27% of the target"), the lines written ("154 lines · 6 out, 1 draft,
-- 1 scheduled"), the kind of poems ("Free verse"), the parts of the book (the plan's acts, named
-- "Part one" and so on) and the poetry notes' own sections (Themes, Images and motifs, Forms,
-- People and places, Sources and epigraphs).
--
-- What this adds, all private to the writer like the rest of the plan (story_plans_select_own):
-- 1. story_plans.target_unit, story_plans.poem_kind and story_plans.added_areas.
-- 2. plan_areas(): the areas a plan shows, from its category, the areas the writer added and any
--    area that already holds something (so a book never loses sight of its own work).
-- 3. Five poetry presets for the notes' sections; a new book of poems starts with them, a
--    30-poem target and three parts. Books of poems that hold no notes yet switch to them now.
-- 4. update_story_plan() saves the three new fields; story_plan() and atlas_section_counts()
--    answer them, with the lines written and the drafts and scheduled poems.
-- No new table, policy or grant: the columns sit on story_plans, which only its writer reads.
-- Who calls it: src/features/atlas/api/storyPlans.ts and api/sectionCounts.ts.

/* ---------- 1. The plan's new fields ---------- */

alter table public.story_plans
  add column target_unit text not null default 'words',
  add column poem_kind text not null default '',
  add column added_areas text[] not null default '{}';

alter table public.story_plans
  add constraint story_plans_target_unit_known
    check (target_unit = any (array['words', 'poems', 'lines'])),
  add constraint story_plans_poem_kind_known
    check (poem_kind = any (array['', 'free_verse', 'rhyming', 'sonnets', 'short_forms',
                                  'prose_poems', 'mixed'])),
  add constraint story_plans_added_areas_known
    check (added_areas <@ array['characters', 'relationships', 'world', 'storyline']);

comment on column public.story_plans.target_unit is
  'What the target counts: words, poems or lines (NEWLOOK-8a-2, board E38). word_target holds the number.';
comment on column public.story_plans.poem_kind is
  'The kind of poems in a book of poems: free_verse, rhyming, sonnets, short_forms, prose_poems or mixed; empty when not said (NEWLOOK-8a-2, board E38).';
comment on column public.story_plans.added_areas is
  'Plan areas the writer added beyond the ones the category starts with: characters, relationships, world, storyline (NEWLOOK-8a-2, board E38).';

/* ---------- 2. The areas a plan shows ---------- */

/**
 * plan_areas: the plan areas one story's Atlas shows, in menu order.
 *
 * Input: the story's ID (the caller has already checked it is theirs).
 * Returns: a text array drawn from characters, relationships, world and storyline.
 * Rule (board E38, "What a plan starts with"): fiction starts with all four; poetry with world
 * (shown as Notes) and storyline (Order of poems); plays with characters (the cast), world and
 * storyline; non-fiction with world (Notes) and storyline (the outline). Areas the writer added
 * join them, and so does any area that already holds something, so nothing written goes out of
 * sight. Ideas, Marketing and Readers are in every plan and aren't listed here.
 * Where it fits: story_plan() and atlas_section_counts() answer it; AtlasSectionNav draws it.
 */
create or replace function public.plan_areas(plan_story_id uuid)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(array_agg(areas.area order by areas.position), '{}')
  from (values (1, 'characters'), (2, 'relationships'), (3, 'world'), (4, 'storyline'))
    as areas (position, area)
  cross join (
    select categories.slug as category_slug, plans.added_areas
    from public.stories
    join public.categories on categories.id = stories.category_id
    join public.story_plans as plans on plans.story_id = stories.id
    where stories.id = plan_story_id
  ) as book
  where areas.area = any (book.added_areas)
     -- What each category starts with (board E38's right column).
     or areas.area = any (case book.category_slug
                            when 'poetry' then array['world', 'storyline']
                            when 'plays' then array['characters', 'world', 'storyline']
                            when 'nonfiction_essays' then array['world', 'storyline']
                            else array['characters', 'relationships', 'world', 'storyline']
                          end)
     -- An area that already holds something stays in sight.
     or (areas.area = 'characters'
         and exists (select 1 from public.book_characters(plan_story_id)))
     or (areas.area = 'relationships'
         and exists (select 1 from public.book_relationships(plan_story_id)));
$$;

comment on function public.plan_areas(uuid) is
  'Internal: the plan areas a story''s Atlas shows, from its category, the areas the writer added and the ones that hold something (NEWLOOK-8a-2, board E38).';
revoke execute on function public.plan_areas(uuid) from public, anon, authenticated;

/* ---------- 3. Poetry's own note sections, target and parts ---------- */

alter table public.story_bible_sections
  drop constraint story_bible_sections_preset_known;
alter table public.story_bible_sections
  add constraint story_bible_sections_preset_known
    check (preset is null or preset = any (array['premise', 'world', 'magic', 'cosmology',
           'factions', 'history', 'glossary', 'themes', 'images', 'forms', 'people_places',
           'sources']));

/**
 * make_bible_sections: gives one plan its default sections, unless it already has sections.
 * A book of poems gets poetry's five (Themes, Images and motifs, Forms, People and places,
 * Sources and epigraphs; board E38); every other book the seven of S1-E17-17.
 * Input: the story's ID and its writer. Internal: make_story_plan() and the backfill.
 */
create or replace function public.make_bible_sections(plan_story_id uuid, writer_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.story_bible_sections (story_id, user_id, preset, position)
  select plan_story_id, writer_id, defaults.preset, defaults.position
  from (values (1, 'premise', false), (2, 'world', false), (3, 'magic', false),
               (4, 'cosmology', false), (5, 'factions', false), (6, 'history', false),
               (7, 'glossary', false),
               (1, 'themes', true), (2, 'images', true), (3, 'forms', true),
               (4, 'people_places', true), (5, 'sources', true))
    as defaults (position, preset, is_for_poems)
  where defaults.is_for_poems = exists (
          select 1 from public.stories
          join public.categories on categories.id = stories.category_id
          where stories.id = plan_story_id and categories.slug = 'poetry')
    and not exists (select 1 from public.story_bible_sections where story_id = plan_story_id);
$$;

comment on function public.make_bible_sections(uuid, uuid) is
  'Internal: the default note sections for a plan that has none: poetry''s five for a book of poems, the seven of S1-E17-17 otherwise (S1-E17-17, NEWLOOK-8a-2).';
revoke execute on function public.make_bible_sections(uuid, uuid) from public, anon, authenticated;

/**
 * make_story_plan: a new story's plan, its three acts and its default note sections
 * (S1-E17-01, S1-E17-17). A book of poems starts with a 30-poem target and three parts named
 * "Part one" to "Part three" (board E38); every other book with 90,000 words and Act I to III.
 * Returns: the new row, unchanged.
 */
create or replace function public.make_story_plan()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  is_poetry boolean;
begin
  -- Step 1: is the new story a book of poems?
  select categories.slug = 'poetry' into is_poetry
  from public.categories where categories.id = new.category_id;
  is_poetry := coalesce(is_poetry, false);
  -- Step 2: the plan, with its category's target (S1-E17-01; board E38).
  insert into public.story_plans (story_id, user_id, word_target, target_unit)
  values (new.id, new.user_id,
          case when is_poetry then 30 else 90000 end,
          case when is_poetry then 'poems' else 'words' end)
  on conflict (story_id) do nothing;
  -- Step 3: the three acts every plan starts with; a book of poems calls them parts.
  insert into public.story_plan_acts (story_id, user_id, position, name)
  select new.id, new.user_id, names.position,
         case when is_poetry then names.part_name else names.act_name end
  from (values (1, 'Act I', 'Part one'), (2, 'Act II', 'Part two'), (3, 'Act III', 'Part three'))
    as names (position, act_name, part_name)
  on conflict (story_id, position) do nothing;
  -- Step 4: the default note sections (S1-E17-17; poetry's own since NEWLOOK-8a-2).
  perform public.make_bible_sections(new.id, new.user_id);
  return new;
end;
$$;

comment on function public.make_story_plan() is
  'Trigger: makes a new story''s plan, its three acts (parts for a book of poems) and its default note sections (S1-E17-01, S1-E17-17, NEWLOOK-8a-2).';

-- Backfill, for books of poems made before this migration. Each step touches only what the
-- writer never changed, so nothing they wrote moves or goes:
-- (a) the untouched 90,000-word target becomes 30 poems;
update public.story_plans as plans
set word_target = 30, target_unit = 'poems'
from public.stories
join public.categories on categories.id = stories.category_id
where plans.story_id = stories.id and categories.slug = 'poetry'
  and plans.word_target = 90000 and plans.target_unit = 'words';

-- (b) the three untouched act names become part names;
update public.story_plan_acts as acts
set name = case acts.name when 'Act I' then 'Part one' when 'Act II' then 'Part two'
                          else 'Part three' end
from public.stories
join public.categories on categories.id = stories.category_id
where acts.story_id = stories.id and categories.slug = 'poetry'
  and (acts.position, acts.name) in ((1, 'Act I'), (2, 'Act II'), (3, 'Act III'));

-- (c) a book of poems whose sections are still the seven unrenamed defaults and hold no entry
-- swaps them for poetry's five.
do $backfill$
declare
  book record;
begin
  for book in
    select stories.id as story_id, stories.user_id
    from public.stories
    join public.categories on categories.id = stories.category_id
    where categories.slug = 'poetry'
      and not exists (select 1 from public.story_bible_entries as entries
                      where entries.story_id = stories.id)
      and not exists (select 1 from public.story_bible_sections as sections
                      where sections.story_id = stories.id
                        and (sections.preset is null or sections.name <> ''
                             or sections.preset not in ('premise', 'world', 'magic', 'cosmology',
                                                        'factions', 'history', 'glossary')))
  loop
    delete from public.story_bible_sections where story_id = book.story_id;
    perform public.make_bible_sections(book.story_id, book.user_id);
  end loop;
end;
$backfill$;

/* ---------- 4. Saving and reading the new fields ---------- */

/**
 * update_story_plan: changes the plan's own fields of one of the caller's stories.
 *
 * Inputs: the story's address and a JSON object with any of logline, series_name, word_target,
 *   target_unit, poem_kind, added_areas (an array), writing_status, publishing_route,
 *   linked_project_label and linked_project_url.
 * Returns: { outcome: 'ok', updated_at } or { outcome: 'not_found' }.
 * Errors: insufficient_privilege when signed out; check_violation from the table's checks
 *   (an unknown unit, kind or area, a target out of range).
 * Where it fits: Book details and Story details on At a glance, and "Add Characters and
 * Relationships" in the plan menu (S1-E17-03, S1-E17-04; board E38).
 */
create or replace function public.update_story_plan(story_slug text, changes jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
  saved_at timestamptz;
  new_areas text[];
begin
  -- Step 1: a signed-in writer and their own live story. A plan is private, so a read-only
  -- account may still plan; the account gate guards what others can see, not the writer's notes.
  if caller_id is null then
    raise exception 'Sign in to change your plan.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;

  -- Step 2: the added areas, when given, as a sorted list without repeats.
  if jsonb_typeof(changes -> 'added_areas') = 'array' then
    select coalesce(array_agg(distinct area order by area), '{}') into new_areas
    from jsonb_array_elements_text(changes -> 'added_areas') as area;
  end if;

  -- Step 3: change only the fields given; the text is trimmed, and the table's checks refuse
  -- anything out of range.
  update public.story_plans set
    logline = coalesce(btrim(changes ->> 'logline'), logline),
    series_name = coalesce(btrim(changes ->> 'series_name'), series_name),
    word_target = coalesce((changes ->> 'word_target')::integer, word_target),
    target_unit = coalesce(changes ->> 'target_unit', target_unit),
    poem_kind = coalesce(changes ->> 'poem_kind', poem_kind),
    added_areas = coalesce(new_areas, added_areas),
    writing_status = coalesce(changes ->> 'writing_status', writing_status),
    publishing_route = coalesce(changes ->> 'publishing_route', publishing_route),
    linked_project_label = coalesce(btrim(changes ->> 'linked_project_label'), linked_project_label),
    linked_project_url = coalesce(btrim(changes ->> 'linked_project_url'), linked_project_url)
  where story_plans.story_id = target_story_id
  returning updated_at into saved_at;

  return jsonb_build_object('outcome', 'ok', 'updated_at', saved_at);
end;
$$;

comment on function public.update_story_plan(text, jsonb) is
  'Changes the plan''s own fields of one of the caller''s stories: logline, series, target and what it counts, kind of poems, added areas, writing status, publishing route and linked project (S1-E17-03, S1-E17-04, NEWLOOK-8a-2).';

/**
 * chapter_line_count: the lines with words in one chapter's current draft (board E38, "154 lines").
 *
 * Input: the draft's Markdown text. Returns: an integer.
 * A line is a line of the text that holds a letter or a digit and isn't a heading, as the
 * reader numbers a poem's lines (poemStanzas.ts): empty lines between stanzas and a poem's own
 * title don't count.
 * Where it fits: story_plan_chapters().
 */
create or replace function public.chapter_line_count(draft text)
returns integer
language sql
immutable
set search_path = ''
as $$
  select count(*)::integer
  from regexp_split_to_table(coalesce(draft, ''), E'\n') as text_line
  where text_line ~ '[[:alnum:]]' and text_line !~ '^\s{0,3}#';
$$;

comment on function public.chapter_line_count(text) is
  'Internal: the lines with words in a chapter''s draft, headings and empty lines aside (NEWLOOK-8a-2, board E38).';
revoke execute on function public.chapter_line_count(text) from public, anon, authenticated;

/**
 * story_plan_chapters: as before (words written, counts and the chapters edited last), plus the
 * lines written and how many are drafts or scheduled (board E38: "154 lines · 6 out, 1 draft,
 * 1 scheduled").
 * Input: the story's ID. Returns: a JSON object. Internal: story_plan().
 */
create or replace function public.story_plan_chapters(plan_story_id uuid)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    -- The words in the writer's current drafts, published or not (S1-E17-06).
    'words_written', coalesce(sum(chapters.word_count), 0),
    'lines_written', coalesce(sum(public.chapter_line_count(chapters.draft_body)), 0),
    'chapter_count', count(*),
    'published_count', count(*) filter (where chapters.status = 'published'),
    'draft_count', count(*) filter (where chapters.status = 'draft'),
    'scheduled_count', count(*) filter (where chapters.status = 'scheduled'),
    'recent', coalesce((
      select jsonb_agg(recent_chapter order by recent_chapter ->> 'edited_at' desc)
      from (
        select jsonb_build_object(
          'code', latest.code, 'position', latest.position, 'title', latest.draft_title,
          'edited_at', coalesce(latest.draft_saved_at, latest.updated_at),
          'status', latest.status, 'scheduled_for', latest.scheduled_for,
          'published_at', latest.last_published_at,
          'planning_status', plans.planning_status
        ) as recent_chapter
        from public.chapters as latest
        left join public.chapter_plans as plans on plans.chapter_id = latest.id
        where latest.story_id = plan_story_id and latest.deleted_at is null
        order by coalesce(latest.draft_saved_at, latest.updated_at) desc
        limit 5
      ) as recent_rows
    ), '[]'::jsonb)
  )
  from public.chapters
  where chapters.story_id = plan_story_id and chapters.deleted_at is null;
$$;

comment on function public.story_plan_chapters(uuid) is
  'Internal: words and lines written, chapter counts by status and the recently edited chapters of one story (S1-E17-06, G10a, NEWLOOK-8a-2).';
revoke execute on function public.story_plan_chapters(uuid) from public, anon, authenticated;

/**
 * story_plan: the at-a-glance page of one of the caller's stories (S1-E17-06, G10a), now with
 * what the target counts, the kind of poems and the areas the plan shows (board E38).
 * Input: the story's address. Returns: { outcome: 'ok', story, plan, acts, chapters, cast } or
 * { outcome: 'not_found' }. Errors: insufficient_privilege when signed out.
 */
create or replace function public.story_plan(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
  result jsonb;
begin
  -- Step 1: a signed-in writer and their own live story.
  if caller_id is null then
    raise exception 'Sign in to see your plan.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;

  -- Step 2: the story's own fields and the plan's, never the user ID (rule 15).
  select jsonb_build_object(
    'outcome', 'ok',
    'story', jsonb_build_object(
      'slug', stories.slug, 'title', stories.title, 'blurb', stories.blurb,
      'category_slug', categories.slug, 'rating', stories.rating,
      'first_published_at', stories.first_published_at
    ),
    'plan', jsonb_build_object(
      'logline', plans.logline, 'series_name', plans.series_name, 'word_target', plans.word_target,
      'target_unit', plans.target_unit, 'poem_kind', plans.poem_kind,
      'areas', to_jsonb(public.plan_areas(stories.id)),
      'writing_status', plans.writing_status, 'publishing_route', plans.publishing_route,
      'linked_project_label', plans.linked_project_label, 'linked_project_url', plans.linked_project_url,
      'updated_at', plans.updated_at
    ),
    'acts', coalesce((
      select jsonb_agg(jsonb_build_object('position', acts.position, 'name', acts.name) order by acts.position)
      from public.story_plan_acts as acts where acts.story_id = stories.id
    ), '[]'::jsonb),
    'chapters', public.story_plan_chapters(stories.id),
    -- Step 3: the cast count and the five characters edited last, with role and line (G10a).
    'cast', jsonb_build_object(
      'count', (select count(*) from public.book_characters(stories.id)),
      'recent', coalesce((
        select jsonb_agg(jsonb_build_object(
                           'id', recent.id, 'name', recent.name, 'role', recent.role,
                           'summary', coalesce(recent.sheet ->> 'summary', ''),
                           'updated_at', recent.updated_at)
                         order by recent.updated_at desc)
        from (select story_characters.id, story_characters.name, story_characters.role,
                     story_characters.sheet, story_characters.updated_at
              from public.book_characters(stories.id) as story_characters
              order by story_characters.updated_at desc limit 5) as recent
      ), '[]'::jsonb))
  )
  into result
  from public.stories
  join public.story_plans as plans on plans.story_id = stories.id
  join public.categories on categories.id = stories.category_id
  where stories.id = target_story_id;
  return result;
end;
$$;

comment on function public.story_plan(text) is
  'The at-a-glance page of one of the caller''s stories: the story, its plan (with the target''s unit, the kind of poems and the areas it shows), acts, chapter numbers and cast (S1-E17-06, G10a, NEWLOOK-8a-2).';

/**
 * atlas_section_counts(story_slug): how many things each Story Atlas section holds (NEWLOOK-8a),
 * plus the story's category and the plan areas it shows, so the menu names and hides sections
 * as board E38 draws them ("Notes", "Order of poems", "Add Characters and Relationships").
 *
 * Input: the address of one of the caller's live stories.
 * Returns: {"outcome":"ok","category_slug":…,"areas":[…],"characters":n,"relationships":n,
 *   "world":n,"storyline":n,"ideas":n,"readers":n}, or {"outcome":"not_found"}.
 * Errors: insufficient_privilege when nobody is signed in.
 * Flow: AtlasSectionNav → this → plan_areas(), book_characters(), book_relationships(),
 * book_bible_entries(), book_ideas(), chapters and story_plans.public_areas.
 */
create or replace function public.atlas_section_counts(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
begin
  -- Step 1: a signed-in writer and their own live story (the same gate as story_plan()).
  if caller_id is null then
    raise exception 'Sign in to see your plan.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;

  -- Step 2: the category and the areas, then one count per section, each read the way its own
  -- page reads it.
  return jsonb_build_object(
    'outcome', 'ok',
    'category_slug', (
      select categories.slug from public.stories
      join public.categories on categories.id = stories.category_id
      where stories.id = target_story_id
    ),
    'areas', to_jsonb(public.plan_areas(target_story_id)),
    'characters', (select count(*) from public.book_characters(target_story_id)),
    'relationships', (select count(*) from public.book_relationships(target_story_id)),
    'world', (select count(*) from public.book_bible_entries(target_story_id)),
    -- The Storyline board shows one card per live chapter.
    'storyline', (
      select count(*) from public.chapters
      where chapters.story_id = target_story_id and chapters.deleted_at is null
    ),
    -- Ideas still open: a note marked done leaves the count (it stays on the page under Done).
    'ideas', (
      select count(*) from public.book_ideas(target_story_id) as ideas where ideas.done_at is null
    ),
    -- How many areas readers can see ("3 on"); 0 when the plan is fully private.
    'readers', coalesce((
      select cardinality(story_plans.public_areas) from public.story_plans
      where story_plans.story_id = target_story_id
    ), 0)
  );
end;
$$;

comment on function public.atlas_section_counts(text) is
  'How many things each Story Atlas section of one of the caller''s live stories holds, with its category and the plan areas it shows: characters, relationships, world entries, chapters, open ideas and areas readers see (NEWLOOK-8a, NEWLOOK-8a-2, boards E21 to E38).';

/**
 * my_story_plans: the caller's story plans for the /plan list (G10a; board E20), newest edit
 * first, now with what each target counts and the poems and lines written, so a book of poems
 * reads "8 of 30 poems" instead of words (board E38).
 * Input: none. Returns: a JSON array of { slug, logline, writing_status, word_target,
 *   target_unit, words_written, lines_written, chapter_count, published_chapters, edited_at }.
 * Errors: insufficient_privilege when signed out.
 */
create or replace function public.my_story_plans()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  -- Step 1: only a signed-in writer has plans.
  if caller_id is null then
    raise exception 'Sign in to see your plans.' using errcode = 'insufficient_privilege';
  end if;

  -- Step 2: the caller's live stories and their plans. The words and lines come from the
  -- chapters' drafts, the same sums the at-a-glance page shows (story_plan_chapters()); a chapter
  -- counts as out once it is published; the edit time is the newest of the plan, the story and
  -- its chapters.
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'slug', listed.slug,
             'logline', listed.logline,
             'writing_status', listed.writing_status,
             'word_target', listed.word_target,
             'target_unit', listed.target_unit,
             'words_written', listed.words_written,
             'lines_written', listed.lines_written,
             'chapter_count', listed.chapter_count,
             'published_chapters', listed.published_chapters,
             'edited_at', listed.edited_at)
           order by listed.edited_at desc)
    from (
      select stories.slug, plans.logline, plans.writing_status, plans.word_target,
        plans.target_unit,
        coalesce(chapter_totals.words_written, 0) as words_written,
        coalesce(chapter_totals.lines_written, 0) as lines_written,
        coalesce(chapter_totals.chapter_count, 0) as chapter_count,
        coalesce(chapter_totals.published_chapters, 0) as published_chapters,
        greatest(plans.updated_at, stories.updated_at, chapter_totals.last_chapter_edit) as edited_at
      from public.stories
      join public.story_plans as plans on plans.story_id = stories.id
      left join lateral (
        select sum(chapters.word_count) as words_written,
          sum(public.chapter_line_count(chapters.draft_body)) as lines_written,
          count(*) as chapter_count,
          count(*) filter (where chapters.status = 'published') as published_chapters,
          max(chapters.updated_at) as last_chapter_edit
        from public.chapters
        where chapters.story_id = stories.id and chapters.deleted_at is null
      ) as chapter_totals on true
      where stories.user_id = caller_id and stories.deleted_at is null
    ) as listed
  ), '[]'::jsonb);
end;
$$;

comment on function public.my_story_plans() is
  'The caller''s story plans for the /plan list, newest edit first: slug, logline, writing status, target and what it counts, words and lines written, chapters, published chapters and the last edit (G10a; bundle 6, board E20; NEWLOOK-8a-2).';
