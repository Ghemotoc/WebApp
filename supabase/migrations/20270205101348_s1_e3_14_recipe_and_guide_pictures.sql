-- S1-E3-14 (COOK-4g): pictures inside recipes and how-to guides.
--
-- What it does: a recipe's and a how-to's fields can now hold pictures: one photo of the dish or
-- of the finished piece, and one on each step. Each is stored as {"id": <picture_checks.id>,
-- "alt": <alt text>}.
-- Why: Robert, 23 Dec 2026, 00:52 UTC ("pictures inside recipes and how-to guides"); before, only
-- written chapters could hold pictures.
-- How a reader gets the file: nothing changes. The editor writes the same pictures into the
-- chapter's text on every save (![alt](picture:<id>)), and get_chapter() and the storage rules
-- read that text, so a picture still being checked or taken down stays hidden here exactly as in
-- a written chapter (S1-E3-09, S1-E10-05). The fields only say where each picture goes.
-- Who calls it: the editor through save_chapter_layout_fields(); readers get the fields through
-- get_chapter(), as before.

-- One picture in the fields, or null.
--
-- What it does: checks the shape: an object with a picture's ID (a lower-case UUID, as the text
-- form needs) and its alt text of 1 to 300 characters (rule 9, the limits of
-- check_chapter_pictures()).
-- Inputs: the JSON value and the field's name for the message. Returns {"id", "alt"} or null.
-- Errors: check_violation with the hint invalid_layout_fields, or picture_needs_alt.
-- Called by: clean_layout_fields() and layout_steps().
create function public.layout_picture(value jsonb, field_name text) returns jsonb
    language plpgsql immutable
    set search_path to ''
    as $$
declare
  picture_id text;
  alt_text text;
begin
  -- Step 1: no picture is null.
  if value is null or jsonb_typeof(value) = 'null' then
    return null;
  end if;
  if jsonb_typeof(value) <> 'object' then
    raise exception '% must be a picture.', field_name using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  -- Step 2: the picture's ID, written as the database writes it.
  picture_id := value ->> 'id';
  if picture_id is null
     or picture_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    raise exception '% needs a picture ID.', field_name using errcode = 'check_violation', hint = 'invalid_layout_fields';
  end if;
  -- Step 3: the alt text, always there (WCAG 2.2, 1.1.1).
  alt_text := public.layout_text(value -> 'alt', 'Alt text', 300);
  if alt_text is null then
    raise exception 'Every picture needs alt text.' using errcode = 'check_violation', hint = 'picture_needs_alt';
  end if;
  return jsonb_build_object('id', picture_id, 'alt', alt_text);
end;
$$;

comment on function public.layout_picture(jsonb, text) is
  'Internal: one tidied picture of a recipe or how-to, its ID and alt text, or null (S1-E3-14).';
revoke all on function public.layout_picture(jsonb, text) from public;

-- The IDs of the pictures in tidied fields: the dish or finished piece, then each step's.
--
-- Inputs: what clean_layout_fields() returned. Returns one row a picture.
-- Called by: save_chapter_layout_fields(), to check each one is the writer's own.
create function public.layout_picture_ids(fields jsonb) returns setof uuid
    language sql immutable
    set search_path to ''
    as $$
  select (fields #>> '{picture,id}')::uuid where fields #>> '{picture,id}' is not null
  union all
  select (step #>> '{picture,id}')::uuid
  from jsonb_array_elements(coalesce(fields -> 'steps', '[]'::jsonb)) as step
  where step #>> '{picture,id}' is not null;
$$;

comment on function public.layout_picture_ids(jsonb) is
  'Internal: the picture IDs inside a recipe''s or how-to''s tidied fields (S1-E3-14).';
revoke all on function public.layout_picture_ids(jsonb) from public;

-- The numbered steps, as in COOK-1, each with its optional picture.
create or replace function public.layout_steps(value jsonb, layout text) returns jsonb
    language plpgsql immutable
    set search_path to ''
    as $$
declare
  step_value jsonb;
  clean_steps jsonb := '[]'::jsonb;
  step_text text;
  step_picture jsonb;
begin
  for step_value in select * from jsonb_array_elements(public.layout_list(value, 'steps', 100)) loop
    if jsonb_typeof(step_value) <> 'object' then
      raise exception 'Each step must be an object.' using errcode = 'check_violation', hint = 'invalid_layout_fields';
    end if;
    step_text := public.layout_text(step_value -> 'text', 'A step', 2000, true);
    step_picture := public.layout_picture(step_value -> 'picture', 'A step''s picture');
    -- A step with neither words nor a picture is a row the writer added and left. One with a
    -- picture alone is kept, so a picture added before its words isn't lost; the editor asks for
    -- the words before publishing.
    if step_text is null and step_picture is null then
      continue;
    end if;
    step_text := coalesce(step_text, '');
    if layout = 'recipe' then
      clean_steps := clean_steps || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('text', step_text,
        'timer_minutes', public.layout_number(step_value -> 'timer_minutes', 'A step''s timer', 1, 43200, true),
        'picture', step_picture)));
    else
      clean_steps := clean_steps || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('text', step_text,
        'check', public.layout_text(step_value -> 'check', 'A step''s check line', 300),
        'picture', step_picture)));
    end if;
  end loop;
  return clean_steps;
end;
$$;

-- The whole set of fields, as in COOK-1, with the photo of the dish or the finished piece.
create or replace function public.clean_layout_fields(layout text, fields jsonb) returns jsonb
    language plpgsql immutable
    set search_path to ''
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
      'picture', public.layout_picture(sent -> 'picture', 'The photo of the dish'),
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
    'picture', public.layout_picture(sent -> 'picture', 'The photo of the finished piece'),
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

-- The required fields still empty, as in COOK-1; a step now counts only when it has words, because
-- a step may be saved with a picture alone while the writer is still working on it.
create or replace function public.layout_fields_missing(layout text, fields jsonb) returns text[]
    language sql immutable
    set search_path to ''
    as $$
  select case layout
    when 'recipe' then array_remove(array[
      case when fields #> '{serves,amount}' is null then 'serves' end,
      case when fields -> 'prep_minutes' is null and fields -> 'cook_minutes' is null then 'time' end,
      case when not jsonb_path_exists(coalesce(fields -> 'ingredients', '[]'), '$[*].item') then 'ingredients' end,
      case when not jsonb_path_exists(coalesce(fields -> 'steps', '[]'), '$[*].text ? (@ != "")') then 'steps' end], null)
    when 'how_to' then array_remove(array[
      case when fields -> 'difficulty' is null then 'difficulty' end,
      case when fields -> 'total_minutes' is null then 'time' end,
      case when not jsonb_path_exists(coalesce(fields -> 'materials', '[]'), '$[*].item') then 'materials' end,
      case when not jsonb_path_exists(coalesce(fields -> 'steps', '[]'), '$[*].text ? (@ != "")') then 'steps' end,
      case when (fields -> 'risky_work') = 'true'::jsonb and fields -> 'safety_notes' is null then 'safety_notes' end], null)
    else '{}'::text[]
  end;
$$;

-- Saving the fields, as in COOK-1, now refusing a picture that isn't the writer's own (the hint
-- picture_unknown, the same as check_chapter_pictures() gives for a written chapter).
create or replace function public.save_chapter_layout_fields(chapter_code text, fields jsonb, expected_version integer) returns jsonb
    language plpgsql security definer
    set search_path to ''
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
  if exists (
    select 1 from public.layout_picture_ids(clean_fields) as used(picture_id)
    where not exists (select 1 from public.picture_checks
                      where picture_checks.id = used.picture_id and picture_checks.user_id = caller_id
                        and picture_checks.kind in ('chapter_picture', 'drawing')
                        and picture_checks.deleted_at is null)
  ) then
    raise exception 'That picture isn''t one of yours (S1-E3-14).'
      using errcode = 'check_violation', hint = 'picture_unknown';
  end if;
  update public.chapters set
    draft_layout_fields = clean_fields,
    draft_version = chapter.draft_version + 1,
    draft_saved_at = saved_time
  where chapters.id = chapter.id;
  return jsonb_build_object('status', 'saved', 'version', chapter.draft_version + 1, 'saved_at', saved_time,
    'missing', to_jsonb(public.layout_fields_missing(chapter.layout, clean_fields)));
end;
$$;
