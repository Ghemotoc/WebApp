-- COOK-1: the contract for recipe and how-to chapters (cookbooks and guides; Robert, 13 Dec 2026,
-- brief https://claude.ai/artifact/YFJRH3naopEcA5ej2SaAQG "Build plan"; live now, not from 18 Jan:
-- Robert, 18 Dec 2026, 21:34 UTC, via the cookbooks thread).
--
-- What it changes:
-- 1. chapters.layout takes two more values, recipe and how_to, beside prose, play and poem.
-- 2. Two new columns hold a recipe's or how-to's typed fields beside the Markdown text, as poems
--    and plays keep theirs: draft_layout_fields (the writer's draft) and published_layout_fields
--    (what readers get). Both are null for the other layouts.
-- 3. clean_layout_fields() checks and tidies the fields; layout_fields_missing() lists the
--    required ones still empty. save_chapter_layout_fields() saves the draft's fields with the
--    same version check as save_chapter_draft().
-- 4. A trigger copies the draft's fields to readers when a chapter is published, scheduled or
--    updated, and refuses that while a required field is empty.
-- 5. set_chapter_layout() offers recipe and how_to only on Non-fiction stories and only while the
--    new recipe_templates flag is on (off until COOK-QA).
-- 6. get_chapter() returns layout_fields with the whole text (never with a teaser or a gate).
-- A recipe is a chapter, so reporting, blocks, ratings and moderation already cover it (rule 6).
-- The fields are plain text: the screens draw them as text, never as HTML or Markdown (rule 8).
-- Who calls it: the chapter editor (COOK-2, COOK-3) and the reader; nothing calls it before the
--   flag goes on.
-- Tests: supabase/tests/database/558-cook1-recipe-and-how-to-fields.test.sql.

-- Step 1: the flag, off until COOK-QA. Public, so the editor can show the two layouts.
insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('recipe_templates', false, true,
   'While on, writers of Non-fiction stories can pick the Recipe and How-to chapter layouts (COOK-1 to COOK-QA).')
on conflict (key) do nothing;

-- Step 2: the two layouts and the two columns.
alter table public.chapters
  drop constraint chapters_layout_known,
  add constraint chapters_layout_known check (layout in ('prose', 'play', 'poem', 'recipe', 'how_to')),
  add column draft_layout_fields jsonb,
  add column published_layout_fields jsonb,
  add constraint chapters_layout_fields_are_objects check (
    (draft_layout_fields is null or jsonb_typeof(draft_layout_fields) = 'object')
    and (published_layout_fields is null or jsonb_typeof(published_layout_fields) = 'object'));

comment on column public.chapters.layout is
  'How the chapter is written and drawn: prose, play, poem, recipe or how_to (LAYOUTS-1, COOK-1). A new chapter takes it from the story''s form; the writer changes it with set_chapter_layout(). is_poem follows it.';
comment on column public.chapters.draft_layout_fields is
  'A recipe''s or how-to''s fields in the writer''s draft (serves, times, ingredients or materials, steps…), checked by clean_layout_fields(); null for other layouts (COOK-1).';
comment on column public.chapters.published_layout_fields is
  'The fields readers get, copied from the draft when the chapter is published or updated (COOK-1).';

/**
 * layout_text: one plain-text field, tidied: trimmed, control characters removed (new lines kept
 * only where many_lines is true), at most max_length characters.
 *
 * Inputs: the JSON value, the field's name for the message, its limit and whether it may hold
 *   new lines. Returns: the text, or null when it is missing or empty.
 * Raises check_violation (hint 'invalid_layout_fields') for a value that isn't text or is too long.
 * Where it fits: clean_layout_fields().
 */
create or replace function public.layout_text(value jsonb, field_name text, max_length integer, many_lines boolean default false)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  clean text;
begin
  -- Step 1: nothing there is null.
  if value is null or jsonb_typeof(value) = 'null' then
    return null;
  end if;
  if jsonb_typeof(value) <> 'string' then
    raise exception '% must be text.', field_name using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  -- Step 2: no control characters; new lines only where the field takes paragraphs.
  clean := value #>> '{}';
  if many_lines then
    clean := regexp_replace(replace(clean, E'\r', ''), E'[\\x00-\\x09\\x0B-\\x1F\\x7F]', '', 'g');
    clean := regexp_replace(clean, E'\n{3,}', E'\n\n', 'g');
  else
    clean := regexp_replace(clean, E'[\\x00-\\x1F\\x7F]+', ' ', 'g');
    clean := regexp_replace(clean, '\s+', ' ', 'g');
  end if;
  clean := btrim(clean, E' \n\t');
  if clean = '' then
    return null;
  end if;
  -- Step 3: the limit.
  if char_length(clean) > max_length then
    raise exception '% can have at most % characters.', field_name, max_length
      using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  return clean;
end;
$$;

comment on function public.layout_text(jsonb, text, integer, boolean) is
  'Internal: one tidied plain-text field of a recipe or how-to, or null (COOK-1).';

/**
 * layout_number: one number field (minutes, servings, a quantity), within its limits.
 *
 * Inputs: the JSON value, the field's name, the lowest and highest values allowed and whether it
 *   must be whole. Returns: the number, or null when missing.
 * Raises check_violation (hint 'invalid_layout_fields') for anything else.
 * Where it fits: clean_layout_fields().
 */
create or replace function public.layout_number(value jsonb, field_name text, lowest numeric, highest numeric, whole boolean)
returns numeric
language plpgsql
immutable
set search_path = ''
as $$
declare
  number_value numeric;
begin
  if value is null or jsonb_typeof(value) = 'null' then
    return null;
  end if;
  if jsonb_typeof(value) <> 'number' then
    raise exception '% must be a number.', field_name using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  number_value := (value #>> '{}')::numeric;
  if number_value < lowest or number_value > highest or (whole and number_value <> trunc(number_value)) then
    raise exception '% must be between % and %.', field_name, lowest, highest
      using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  return number_value;
end;
$$;

comment on function public.layout_number(jsonb, text, numeric, numeric, boolean) is
  'Internal: one number field of a recipe or how-to within its limits, or null (COOK-1).';

/**
 * layout_list: a JSON list field, checked to be a list of at most max_items entries.
 *
 * Inputs: the JSON value, the field's name and the limit. Returns: the list ('[]' when missing).
 * Raises check_violation (hint 'invalid_layout_fields') for anything else.
 * Where it fits: clean_layout_fields().
 */
create or replace function public.layout_list(value jsonb, field_name text, max_items integer)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
begin
  if value is null or jsonb_typeof(value) = 'null' then
    return '[]'::jsonb;
  end if;
  if jsonb_typeof(value) <> 'array' or jsonb_array_length(value) > max_items then
    raise exception '% must be a list of at most % entries.', field_name, max_items
      using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  return value;
end;
$$;

comment on function public.layout_list(jsonb, text, integer) is
  'Internal: a list field of a recipe or how-to, at most so many entries (COOK-1).';

/**
 * layout_amount_rows: ingredient or material rows. Each row is either a group heading
 * {"heading"} (ingredients only) or {"quantity", "unit", "item", "note"}; rows with nothing in
 * them are dropped.
 *
 * Inputs: the list, its field name and whether headings are allowed. Returns: the tidied list.
 * Raises check_violation (hint 'invalid_layout_fields') for a bad row.
 * Where it fits: clean_layout_fields().
 */
create or replace function public.layout_amount_rows(value jsonb, field_name text, allow_headings boolean)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  row_value jsonb;
  clean_rows jsonb := '[]'::jsonb;
  heading text;
  item text;
  quantity numeric;
  unit text;
  note text;
begin
  for row_value in select * from jsonb_array_elements(public.layout_list(value, field_name, 100)) loop
    if jsonb_typeof(row_value) <> 'object' then
      raise exception 'Each row of % must be an object.', field_name
        using errcode = 'check_violation', hint = 'invalid_layout_fields';
    end if;
    -- Step 1: a group heading ("For the dough"), where the field takes them.
    heading := public.layout_text(row_value -> 'heading', field_name || ' heading', 80);
    if heading is not null then
      if not allow_headings then
        raise exception '% has no group headings.', field_name using errcode = 'check_violation', hint = 'invalid_layout_fields';
      end if;
      clean_rows := clean_rows || jsonb_build_array(jsonb_build_object('heading', heading));
      continue;
    end if;
    -- Step 2: an amount row; the reader scales the quantity, the unit stays as written.
    quantity := public.layout_number(row_value -> 'quantity', field_name || ' quantity', 0.0001, 100000, false);
    unit := public.layout_text(row_value -> 'unit', field_name || ' unit', 30);
    item := public.layout_text(row_value -> 'item', field_name || ' item', 120);
    note := public.layout_text(row_value -> 'note', field_name || ' note', 120);
    if item is null and quantity is null and unit is null and note is null then
      continue;
    end if;
    clean_rows := clean_rows || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
      'quantity', quantity, 'unit', unit, 'item', item, 'note', note)));
  end loop;
  return clean_rows;
end;
$$;

comment on function public.layout_amount_rows(jsonb, text, boolean) is
  'Internal: tidied ingredient or material rows (quantity, unit, item, note; headings for ingredients) (COOK-1).';

/**
 * layout_steps: numbered steps. A recipe step may hold a timer in minutes; a how-to step may
 * hold a check line ("the seam should lie flat"). Empty steps are dropped.
 *
 * Inputs: the list and the layout. Returns: the tidied list.
 * Raises check_violation (hint 'invalid_layout_fields') for a bad step.
 * Where it fits: clean_layout_fields().
 */
create or replace function public.layout_steps(value jsonb, layout text)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  step_value jsonb;
  clean_steps jsonb := '[]'::jsonb;
  step_text text;
begin
  for step_value in select * from jsonb_array_elements(public.layout_list(value, 'steps', 100)) loop
    if jsonb_typeof(step_value) <> 'object' then
      raise exception 'Each step must be an object.' using errcode = 'check_violation', hint = 'invalid_layout_fields';
    end if;
    step_text := public.layout_text(step_value -> 'text', 'A step', 2000, true);
    if step_text is null then
      continue;
    end if;
    if layout = 'recipe' then
      clean_steps := clean_steps || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('text', step_text,
        'timer_minutes', public.layout_number(step_value -> 'timer_minutes', 'A step''s timer', 1, 43200, true))));
    else
      clean_steps := clean_steps || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('text', step_text,
        'check', public.layout_text(step_value -> 'check', 'A step''s check line', 300))));
    end if;
  end loop;
  return clean_steps;
end;
$$;

comment on function public.layout_steps(jsonb, text) is
  'Internal: tidied numbered steps, with a timer (recipe) or a check line (how-to) (COOK-1).';

/**
 * layout_short_list: a list of short texts (tips and swaps, tools), empty ones dropped.
 *
 * Inputs: the list, its field name, the most entries and the longest entry. Returns: the list.
 * Raises check_violation (hint 'invalid_layout_fields') for a bad entry.
 * Where it fits: clean_layout_fields().
 */
create or replace function public.layout_short_list(value jsonb, field_name text, max_items integer, max_length integer)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select coalesce(jsonb_agg(to_jsonb(cleaned.entry) order by cleaned.place), '[]'::jsonb)
  from (
    select public.layout_text(entries.value, field_name, max_length) as entry, entries.place
    from jsonb_array_elements(public.layout_list(value, field_name, max_items)) with ordinality as entries (value, place)
  ) as cleaned
  where cleaned.entry is not null;
$$;

comment on function public.layout_short_list(jsonb, text, integer, integer) is
  'Internal: a tidied list of short texts (tips, tools) (COOK-1).';

/**
 * layout_ticks: ticks from a fixed list (allergens, diet), kept in the list's order, no repeats.
 *
 * Inputs: the list, its field name and the allowed keys. Returns: the ticked keys.
 * Raises check_violation (hint 'invalid_layout_fields') for a key not on the list.
 * Where it fits: clean_layout_fields().
 */
create or replace function public.layout_ticks(value jsonb, field_name text, allowed text[])
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  ticked text[];
begin
  select coalesce(array_agg(entries.value #>> '{}'), '{}') into ticked
  from jsonb_array_elements(public.layout_list(value, field_name, 40)) as entries (value);
  if not ticked <@ allowed then
    raise exception '% has a tick that isn''t on its list.', field_name
      using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  return coalesce((select jsonb_agg(to_jsonb(key) order by place)
                   from unnest(allowed) with ordinality as keys (key, place)
                   where key = any (ticked)), '[]'::jsonb);
end;
$$;

comment on function public.layout_ticks(jsonb, text, text[]) is
  'Internal: ticks from a fixed list in list order (COOK-1).';

/**
 * clean_layout_fields: checks and tidies a recipe's or how-to's fields. Drafts may be partial,
 * so nothing is required here (layout_fields_missing() says what publishing needs). Unknown keys
 * are left out.
 *
 * Recipe: serves {amount, unit}, prep_minutes, cook_minutes, rest_minutes, ingredients (rows and
 *   headings), steps (text, timer_minutes), tips, story_behind, allergens (the 14 the EU lists),
 *   diet (vegetarian, vegan, gluten_free; board K04). The story behind it is free text only: there is no field for a
 *   relative's name or relationship (the brief, "The story behind it"; CLAUDE.md rule 5).
 * How-to: difficulty (easy, some_practice, advanced), total_minutes, waiting_minutes, makes (what
 *   it makes, board K02), risky_work (true when it uses sharp or power tools, heat or chemicals:
 *   then safety notes are required, board K02), materials, tools, safety_notes, steps (text,
 *   check), story_behind.
 *
 * Inputs: the layout and the fields as sent. Returns: the tidied fields (an object).
 * Raises check_violation (hint 'invalid_layout_fields') for a field that breaks its rule, and
 *   (hint 'wrong_layout') for a layout that has no fields.
 * Where it fits: save_chapter_layout_fields().
 */
create or replace function public.clean_layout_fields(layout text, fields jsonb)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  sent jsonb := coalesce(fields, '{}'::jsonb);
  serves_amount numeric;
  serves_unit text;
  difficulty text;
begin
  -- Step 1: an object, for one of the two layouts.
  if layout not in ('recipe', 'how_to') then
    raise exception 'Only recipe and how-to chapters have fields.' using errcode = 'check_violation', hint = 'wrong_layout';
  end if;
  if jsonb_typeof(sent) <> 'object' then
    raise exception 'The fields must be an object.' using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  -- Step 2: a recipe.
  if layout = 'recipe' then
    if sent -> 'serves' is not null and jsonb_typeof(sent -> 'serves') not in ('object', 'null') then
      raise exception 'Serves must be an amount and a unit.' using errcode = 'check_violation', hint = 'invalid_layout_fields';
    end if;
    serves_amount := public.layout_number(sent #> '{serves,amount}', 'Serves', 0.25, 1000, false);
    serves_unit := public.layout_text(sent #> '{serves,unit}', 'Serves unit', 40);
    return jsonb_strip_nulls(jsonb_build_object(
      'serves', case when serves_amount is not null or serves_unit is not null
                     then jsonb_strip_nulls(jsonb_build_object('amount', serves_amount, 'unit', serves_unit)) end,
      'prep_minutes', public.layout_number(sent -> 'prep_minutes', 'Prep time', 0, 43200, true),
      'cook_minutes', public.layout_number(sent -> 'cook_minutes', 'Cook time', 0, 43200, true),
      'rest_minutes', public.layout_number(sent -> 'rest_minutes', 'Resting time', 0, 43200, true),
      'ingredients', public.layout_amount_rows(sent -> 'ingredients', 'Ingredients', true),
      'steps', public.layout_steps(sent -> 'steps', 'recipe'),
      'tips', public.layout_short_list(sent -> 'tips', 'Tips and swaps', 20, 300),
      'story_behind', public.layout_text(sent -> 'story_behind', 'The story behind it', 4000, true),
      'allergens', public.layout_ticks(sent -> 'allergens', 'Allergens',
        array['celery', 'gluten', 'crustaceans', 'eggs', 'fish', 'lupin', 'milk', 'molluscs', 'mustard',
              'nuts', 'peanuts', 'sesame', 'soya', 'sulphites']),
      'diet', public.layout_ticks(sent -> 'diet', 'Diet', array['vegetarian', 'vegan', 'gluten_free'])));
  end if;
  -- Step 3: a how-to.
  difficulty := public.layout_text(sent -> 'difficulty', 'Difficulty', 20);
  if difficulty is not null and difficulty not in ('easy', 'some_practice', 'advanced') then
    raise exception 'Difficulty is easy, some_practice or advanced.' using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  if coalesce(jsonb_typeof(sent -> 'risky_work'), 'null') not in ('boolean', 'null') then
    raise exception 'Risky work is true or false.' using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'difficulty', difficulty,
    'makes', public.layout_text(sent -> 'makes', 'Makes', 120),
    'risky_work', case when (sent -> 'risky_work') = 'true'::jsonb then true end,
    'total_minutes', public.layout_number(sent -> 'total_minutes', 'Time', 0, 525600, true),
    'waiting_minutes', public.layout_number(sent -> 'waiting_minutes', 'Drying or waiting time', 0, 525600, true),
    'materials', public.layout_amount_rows(sent -> 'materials', 'Materials', false),
    'tools', public.layout_short_list(sent -> 'tools', 'Tools', 40, 120),
    'safety_notes', public.layout_text(sent -> 'safety_notes', 'Safety notes', 1000, true),
    'steps', public.layout_steps(sent -> 'steps', 'how_to'),
    'story_behind', public.layout_text(sent -> 'story_behind', 'The story behind it', 4000, true)));
end;
$$;

comment on function public.clean_layout_fields(text, jsonb) is
  'Checks and tidies a recipe''s or how-to''s fields; partial drafts allowed, unknown keys left out (COOK-1).';

/**
 * layout_fields_missing: the required fields a recipe or how-to still lacks before readers can
 * get it. Recipe: serves, prep or cook time, at least one ingredient, at least one step. How-to:
 * difficulty, time, at least one material, at least one step, and safety notes when the writer
 * ticked that the work uses sharp or power tools, heat or chemicals (board K02).
 *
 * Inputs: the layout and the (tidied) fields. Returns: the missing field names, in form order;
 *   empty for other layouts.
 * Where it fits: the publish trigger below; the editor shows the same list (COOK-2, COOK-3).
 */
create or replace function public.layout_fields_missing(layout text, fields jsonb)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select case layout
    when 'recipe' then array_remove(array[
      case when fields #> '{serves,amount}' is null then 'serves' end,
      case when fields -> 'prep_minutes' is null and fields -> 'cook_minutes' is null then 'time' end,
      case when not jsonb_path_exists(coalesce(fields -> 'ingredients', '[]'), '$[*].item') then 'ingredients' end,
      case when coalesce(jsonb_array_length(fields -> 'steps'), 0) = 0 then 'steps' end], null)
    when 'how_to' then array_remove(array[
      case when fields -> 'difficulty' is null then 'difficulty' end,
      case when fields -> 'total_minutes' is null then 'time' end,
      case when not jsonb_path_exists(coalesce(fields -> 'materials', '[]'), '$[*].item') then 'materials' end,
      case when coalesce(jsonb_array_length(fields -> 'steps'), 0) = 0 then 'steps' end,
      case when (fields -> 'risky_work') = 'true'::jsonb and fields -> 'safety_notes' is null then 'safety_notes' end], null)
    else '{}'::text[]
  end;
$$;

comment on function public.layout_fields_missing(text, jsonb) is
  'The required recipe or how-to fields still empty, in form order; empty for other layouts (COOK-1).';

/**
 * save_chapter_layout_fields: saves the fields of the caller's own recipe or how-to chapter
 * draft, with the same version check as save_chapter_draft(): a stale version changes nothing.
 *
 * Inputs: the chapter's code, the fields and the draft version the editor holds.
 * Returns: {status: saved, version, saved_at, missing} or {status: not_active | not_found |
 *   wrong_layout | conflict, version, saved_at}.
 * Raises insufficient_privilege when signed out; check_violation (hint 'invalid_layout_fields')
 *   from clean_layout_fields().
 * Where it fits: the chapter editor saves the text with save_chapter_draft() and the fields with
 *   this, each moving the version on (COOK-2, COOK-3).
 */
create or replace function public.save_chapter_layout_fields(chapter_code text, fields jsonb, expected_version integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  chapter public.chapters;
  clean_fields jsonb;
  saved_time timestamptz := now();
begin
  -- Step 1: a signed-in writer who may write.
  if caller_id is null then
    raise exception 'Sign in to save a chapter.' using errcode = 'insufficient_privilege';
  end if;
  if not public.is_active_member() then
    return jsonb_build_object('status', 'not_active');
  end if;
  -- Step 2: their own live chapter, locked, in one of the two layouts.
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null
  for update;
  if not found then
    return jsonb_build_object('status', 'not_found');
  end if;
  if chapter.layout not in ('recipe', 'how_to') then
    return jsonb_build_object('status', 'wrong_layout');
  end if;
  -- Step 3: another device saved first: tell the editor, change nothing.
  if chapter.draft_version <> expected_version then
    return jsonb_build_object('status', 'conflict', 'version', chapter.draft_version, 'saved_at', chapter.draft_saved_at);
  end if;
  -- Step 4: the rules, then save and move the version on.
  clean_fields := public.clean_layout_fields(chapter.layout, fields);
  update public.chapters set
    draft_layout_fields = clean_fields,
    draft_version = chapter.draft_version + 1,
    draft_saved_at = saved_time
  where chapters.id = chapter.id;
  return jsonb_build_object('status', 'saved', 'version', chapter.draft_version + 1, 'saved_at', saved_time,
    'missing', to_jsonb(public.layout_fields_missing(chapter.layout, clean_fields)));
end;
$$;

comment on function public.save_chapter_layout_fields(text, jsonb, integer) is
  'Saves the caller''s own recipe or how-to draft fields with the draft version check (COOK-1).';

revoke all on function public.save_chapter_layout_fields(text, jsonb, integer) from public, anon;
grant execute on function public.save_chapter_layout_fields(text, jsonb, integer) to authenticated;

/**
 * chapters_publish_layout_fields: trigger before a chapter row changes. When the chapter is
 * published (last_published_at moves), updated (edited_at moves) or scheduled (scheduled_for is
 * set), a recipe's or how-to's draft fields become what readers get; other layouts carry none.
 * A writer's own action is refused while a required field is empty; the scheduled publisher
 * (no signed-in caller) is never stopped, so one chapter can't hold up the others.
 *
 * Inputs: the old and new rows. Returns: the new row.
 * Raises check_violation (hint 'layout_fields_missing') when a writer publishes, schedules or
 *   updates a recipe or how-to with a required field empty.
 * Where it fits: chapter_publish_now(), update_published_chapter() and schedule_chapter().
 */
create or replace function public.chapters_publish_layout_fields()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  is_publishing boolean := new.last_published_at is distinct from old.last_published_at
                           or new.edited_at is distinct from old.edited_at;
  is_scheduling boolean := new.scheduled_for is not null and new.scheduled_for is distinct from old.scheduled_for;
begin
  if not is_publishing and not is_scheduling then
    return new;
  end if;
  -- Step 1: a writer can't publish or schedule a recipe or how-to with a required field empty.
  if new.layout in ('recipe', 'how_to') and (select auth.uid()) is not null
     and cardinality(public.layout_fields_missing(new.layout, new.draft_layout_fields)) > 0 then
    raise exception 'Fill in %, then publish.', array_to_string(public.layout_fields_missing(new.layout, new.draft_layout_fields), ', ')
      using errcode = 'check_violation', hint = 'layout_fields_missing';
  end if;
  -- Step 2: on publishing, readers get the draft's fields (none for the other layouts).
  if is_publishing then
    new.published_layout_fields := case when new.layout in ('recipe', 'how_to') then new.draft_layout_fields end;
  end if;
  return new;
end;
$$;

comment on function public.chapters_publish_layout_fields() is
  'Trigger: a recipe''s or how-to''s draft fields go to readers when it is published or updated; a writer can''t publish one with a required field empty (COOK-1).';

-- The helpers and the trigger are internal: only the functions above call them.
revoke all on function public.layout_text(jsonb, text, integer, boolean) from public, anon, authenticated;
revoke all on function public.layout_number(jsonb, text, numeric, numeric, boolean) from public, anon, authenticated;
revoke all on function public.layout_list(jsonb, text, integer) from public, anon, authenticated;
revoke all on function public.layout_amount_rows(jsonb, text, boolean) from public, anon, authenticated;
revoke all on function public.layout_steps(jsonb, text) from public, anon, authenticated;
revoke all on function public.layout_short_list(jsonb, text, integer, integer) from public, anon, authenticated;
revoke all on function public.layout_ticks(jsonb, text, text[]) from public, anon, authenticated;
revoke all on function public.clean_layout_fields(text, jsonb) from public, anon, authenticated;
revoke all on function public.layout_fields_missing(text, jsonb) from public, anon, authenticated;
revoke all on function public.chapters_publish_layout_fields() from public, anon, authenticated;

create trigger chapters_publish_layout_fields
  before update of last_published_at, edited_at, scheduled_for on public.chapters
  for each row execute function public.chapters_publish_layout_fields();

/**
 * set_chapter_layout: changes the caller's own chapter's layout (LAYOUTS-1), now also to recipe or
 * how_to (COOK-1): those two only on a Non-fiction story and while the recipe_templates flag is on.
 *
 * Inputs: the chapter's code and the layout.
 * Returns: 'ok', 'unknown_layout', 'not_allowed' (recipe or how_to where they aren't offered) or
 *   'not_found'.
 * Raises insufficient_privilege when signed out.
 * Where it fits: the chapter editor's layout picker.
 */
create or replace function public.set_chapter_layout(chapter_code text, chapter_layout text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  chapter public.chapters;
begin
  -- Step 1: a signed-in writer, and one of the five layouts.
  if caller_id is null then
    raise exception 'Sign in to change a chapter.' using errcode = 'insufficient_privilege';
  end if;
  if chapter_layout is null or chapter_layout not in ('prose', 'play', 'poem', 'recipe', 'how_to') then
    return 'unknown_layout';
  end if;
  -- Step 2: only their own live chapter.
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null;
  if not found then
    return 'not_found';
  end if;
  -- Step 3: recipes and how-tos are for Non-fiction stories, while the flag is on (COOK-1).
  if chapter_layout in ('recipe', 'how_to') and (
       not public.is_feature_enabled('recipe_templates')
       or not exists (select 1 from public.stories join public.categories on categories.id = stories.category_id
                      where stories.id = chapter.story_id and categories.slug = 'nonfiction_essays')) then
    return 'not_allowed';
  end if;
  update public.chapters set layout = chapter_layout, updated_at = now() where chapters.id = chapter.id;
  return 'ok';
end;
$$;

comment on function public.set_chapter_layout(text, text) is
  'Changes the caller''s own chapter''s layout: prose, play or poem; recipe or how_to on Non-fiction stories while recipe_templates is on (LAYOUTS-1, COOK-1).';

-- Step 3: get_chapter() with the fields (COOK-1); everything else as before.
CREATE OR REPLACE FUNCTION "public"."get_chapter"("story_slug" "text", "chapter_code" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  caller_id uuid := (select auth.uid());
  story public.stories;
  first_edition public.stories;
  chapter public.chapters;
  source_chapter public.chapters;
  source_ids uuid[];
  place integer;
  earlier_place integer;
  kind_number integer;
  story_json jsonb;
  editions_json jsonb;
  text_to_send text;
  teaser_words integer;
  app_only boolean;
  open_to_visitors boolean;
  awaits_adult_answer boolean;
  mature_gate text;
begin
  -- Step 1: the story, if this caller may read it (age, blocks, deleted, moderated).
  select * into story from public.reader_visible_story(story_slug);
  if not found then
    return null;
  end if;
  select * into first_edition from public.stories
  where stories.id = coalesce(story.edition_of_story_id, story.id);

  -- Step 2: the chapter, published and not moderated away. `source_chapter` is the first
  -- edition's chapter it stands for (itself, in a story with one language).
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.story_id = story.id;
  if found and public.chapter_is_readable(chapter.id) then
    select * into source_chapter from public.chapters
    where chapters.id = coalesce(chapter.translation_of_chapter_id, chapter.id);
  elsif story.edition_of_story_id is not null then
    -- A chapter of the first edition asked for under this edition's address: the reader switched
    -- language or followed "next" onto a chapter that may not be translated yet.
    select * into source_chapter from public.chapters
    where chapters.code = chapter_code and chapters.story_id = first_edition.id;
    if not found or not public.chapter_is_readable(source_chapter.id) then
      return null;
    end if;
    select * into chapter from public.chapters
    where chapters.story_id = story.id and chapters.translation_of_chapter_id = source_chapter.id
      and public.chapter_is_readable(chapters.id);
    if not found then
      chapter := null;
    end if;
  else
    return null;
  end if;

  -- Step 3: its place among the story's chapters readers can open, for "Chapter n of N" and the
  -- arrows. Every edition counts in the first edition's chapters, so the number stays the same
  -- when the reader changes language.
  select array_agg(others.id order by others.position) into source_ids
  from public.chapters as others
  where others.story_id = first_edition.id and public.chapter_is_readable(others.id);
  place := array_position(source_ids, source_chapter.id);
  -- CHAPTER-KINDS: the number readers see counts only the chapters of the kind "chapter", so a
  -- prologue before chapter one leaves chapter one as chapter one. The kind is the first edition's.
  kind_number := case when source_chapter.kind = 'chapter' then (
    select count(*)::integer
    from unnest(source_ids[1:place]) as earlier (source_id)
    join public.chapters as earlier_chapters on earlier_chapters.id = earlier.source_id
    where earlier_chapters.kind = 'chapter') end;

  story_json := jsonb_build_object(
    'slug', story.slug,
    'title', story.title,
    'language_code', story.language_code,
    -- HISTDOC-1 (board B25): the context note above chapter 1 and the side note on every chapter.
    'historical_document', public.historical_document_json(story),
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', profiles.handle,
        'classic_author', public.story_classic_author(story.id))
      from public.profiles where profiles.id = story.user_id));

  editions_json := public.story_editions_json(story, source_chapter.id);

  -- Step 4: this edition doesn't have the chapter yet (handoff, "A chapter that isn't translated").
  -- The answer names the original to read instead and the nearest earlier chapter this edition has.
  if chapter.id is null then
    select max(earlier.spot) into earlier_place
    from unnest(source_ids) with ordinality as earlier (source_id, spot)
    where earlier.spot < place and exists (
      select 1 from public.chapters as translations
      where translations.story_id = story.id and translations.translation_of_chapter_id = earlier.source_id
        and public.chapter_is_readable(translations.id));
    return jsonb_build_object(
      'missing_translation', true,
      'story', story_json,
      'number', place,
      -- CHAPTER-KINDS: the kind (prologue, epilogue, …) and the number among chapters only;
      -- "number" stays the place among everything readers can open, for the arrows.
      'kind', source_chapter.kind,
      'kind_number', kind_number,
      'last_kind_number', public.story_last_kind_number(first_edition.id),
      'total', array_length(source_ids, 1),
      'original', jsonb_build_object(
        'slug', first_edition.slug,
        'language_code', first_edition.language_code,
        'code', source_chapter.code,
        'title', source_chapter.published_title),
      -- "Ana Vlad has translated chapters 1 to 4": the unbroken run from chapter one, and the
      -- translator of a classic (a member's story is translated by its writer).
      'translated_through', coalesce((
        select min(gaps.spot) - 1
        from unnest(source_ids) with ordinality as gaps (source_id, spot)
        where not exists (
          select 1 from public.chapters as translations
          where translations.story_id = story.id and translations.translation_of_chapter_id = gaps.source_id
            and public.chapter_is_readable(translations.id))), 0),
      -- CALM-6: "of N" only while a last chapter is marked, counted in the first edition.
      'last_chapter_number', public.story_last_chapter_number(first_edition.id),
      'translator_name', (select works.translator_name from public.classic_works as works
        where works.story_id = story.id),
      'previous_number', earlier_place,
      'previous_code', case when earlier_place is not null then
        public.edition_chapter_code(story.id, first_edition.id, source_ids[earlier_place]) end,
      'editions', editions_json);
  end if;

  -- Step 5: the text. GAPS-15: none on the web while "In the app only" applies, except for the
  -- writer; otherwise all of it for a signed-in reader and the teaser for a signed-out visitor.
  app_only := public.story_app_only_applies(story.is_app_only)
    and story.user_id is distinct from caller_id;
  -- CALM-9m (Robert, 23 Nov 2026, 09:04 UTC): a visitor opens an 18+ story's page, but its text
  -- only once they have said in this browser that they are 18 or over.
  -- NEWLOOK-7b (board D15): a poem rated above its book counts with its own rating.
  awaits_adult_answer := caller_id is null
    and greatest(story.rating, coalesce(chapter.own_rating, story.rating)) in ('16_plus', '18_plus')
    and not public.visitor_said_adult();
  -- GROWTH-2 (Robert, 26 Nov 2026, 15:11 UTC): a public-domain classic is read whole by
  -- visitors too, so search engines can list its chapters; a writer's own story keeps the teaser.
  -- MATURE-1 (boards B23, B23b; Robert, 16 Dec 2026, 18:15 UTC): an Adult work staff flagged
  -- as mature content sends no text until the reader answers the mature question (once a
  -- signed-in account, each visit a visitor), or passes the age check where the law asks for it.
  mature_gate := public.mature_gate_for(story);
  open_to_visitors := story.classic_author_id is not null;
  if app_only or awaits_adult_answer or mature_gate is not null then
    text_to_send := '';
  elsif caller_id is not null or open_to_visitors then
    text_to_send := chapter.published_body;
  else
    select coalesce((settings.value #>> '{}')::integer, 600) into teaser_words
    from public.settings where settings.key = 'teaser_length';
    text_to_send := public.teaser_of(chapter.published_body, coalesce(teaser_words, 600));
  end if;

  -- Step 6: the answer, with the pictures and cards in the text that is sent.
  return jsonb_build_object(
    'story', story_json,
    'id', chapter.id,
    'code', chapter.code,
    'title', chapter.published_title,
    'number', place,
    -- CHAPTER-KINDS: the kind (prologue, epilogue, …) and the number among chapters only;
    -- "number" stays the place among everything readers can open, for the arrows.
    'kind', source_chapter.kind,
    'kind_number', kind_number,
    'last_kind_number', public.story_last_kind_number(first_edition.id),
    'total', array_length(source_ids, 1),
    -- CALM-6: "of N" only while a last chapter is marked (null otherwise), and the next
    -- scheduled chapter for "Next chapter Thursday". Numbers count in the first edition.
    'last_chapter_number', public.story_last_chapter_number(first_edition.id),
    'next_chapter', public.next_chapter_json(first_edition.id),
    'previous_code', case when place > 1 then
      public.edition_chapter_code(story.id, first_edition.id, source_ids[place - 1]) end,
    -- CHAPTER-KINDS: what the next one is, for "Next: Chapter 2" or "Next: Epilogue".
    'next_kind', (select next_chapters.kind from public.chapters as next_chapters
      where next_chapters.id = source_ids[place + 1]),
    'next_kind_number', (select (
        select count(*)::integer
        from unnest(source_ids[1:place]) as earlier (source_id)
        join public.chapters as earlier_chapters on earlier_chapters.id = earlier.source_id
        where earlier_chapters.kind = 'chapter') + 1
      from public.chapters as next_chapters
      where next_chapters.id = source_ids[place + 1] and next_chapters.kind = 'chapter'),
    'next_code', case when place < array_length(source_ids, 1) then
      public.edition_chapter_code(story.id, first_edition.id, source_ids[place + 1]) end,
    'published_at', chapter.first_published_at,
    'edited_at', chapter.edited_at,
    'minutes_to_read', greatest(1, ceil(coalesce(chapter.published_word_count, 0) / 200.0))::integer,
    'is_owner', story.user_id = caller_id,
    'needs_sign_in', caller_id is null and not app_only and not open_to_visitors,
    'is_teaser', caller_id is null and not app_only and not awaits_adult_answer
      and mature_gate is null and not open_to_visitors,
    'app_only', app_only,
    -- CALM-9m: true while a visitor hasn't yet said they are 18 or over (no text is sent).
    'needs_adult_answer', awaits_adult_answer,
    -- MATURE-1: null, or what the mature gate asks first: answer, age_check or log_in.
    'mature_gate', mature_gate,
    -- MUST-2: a poem's lines and stanzas are drawn as written.
    'is_poem', chapter.is_poem,
    -- LAYOUTS-3: how the chapter is drawn (prose, play or poem), and for a play the story's list
    -- of characters, shown at the start of the chapter and behind the Characters button.
    'layout', chapter.layout,
    'play_cast', case when chapter.layout = 'play' then story.play_cast else '[]'::jsonb end,
    -- LAYOUTS-4: a poem's alignment, left or centre (board D15's "This poem" panel).
    'poem_alignment', chapter.poem_alignment,
    -- NEWLOOK-7b (board D15): readers see a poem's line numbers only when its writer turned them on.
    'show_line_numbers', chapter.show_line_numbers,
    -- COOK-1: a recipe's or how-to's fields (serves, times, ingredients, steps…), only with the
    -- whole text: a visitor's teaser and a gated chapter carry none.
    'layout_fields', case when chapter.layout in ('recipe', 'how_to') and text_to_send = chapter.published_body
                          and text_to_send <> '' then chapter.published_layout_fields end,
    'text_continues', not app_only and not awaits_adult_answer and mature_gate is null
      and public.word_total(text_to_send) < public.word_total(chapter.published_body),
    'body', text_to_send,
    'pictures', public.chapter_picture_states(text_to_send, story.user_id),
    'embeds', public.chapter_embed_states(text_to_send, story.user_id),
    -- TRANSLATE-1a: the "Read in" switch, each language with its address for this same chapter;
    -- empty for a story in one language (Robert, 16 Nov 2026, 12:23 UTC).
    'editions', editions_json,
    -- The language the story was written in and a classic's translator, for the credit under
    -- the title; only for a story in several languages.
    'edition', case when jsonb_array_length(editions_json) > 0 then public.story_edition_json(story) end);
end;
$$;


comment on function public.get_chapter(text, text) is
  'A chapter as readers see it, the teaser for signed-out visitors; null when the reader may not (rating, blocks, deleted, moderated, unpublished). A play also carries its layout and the story''s cast, a poem its alignment, a recipe or how-to its fields with the whole text (S1-E4-01a, S1-E4-04, S1-E6-03, LAYOUTS-3, LAYOUTS-4, COOK-1).';
