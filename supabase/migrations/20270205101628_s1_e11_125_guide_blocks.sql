/*
 * Migration: visual blocks in the writing guides, and no word limit (S1-E11-125; epic S1-E11).
 *
 * Why: a guide writer picks a ready block and fills in a form, so a visual guide needs no designer.
 * Robert, 28 Dec 2026: "The design should accommodate your writing, not vice versa.", so the limits on
 * a guide's texts go. The guide title, the card line and the search fields keep theirs, because link
 * pictures, cards and search results cut long text.
 * What it adds: a step may hold a list "blocks" (six types), and the exercise (tryIt), the classic
 * example and the guide itself get a few optional parts. Everything stays inside cms_versions.content,
 * so there is no new table and the apps, which skip parts they don't know, read guides as before.
 * The names: handoffs/2026-12-28_new-guide-page/2026-12-28_guide-blocks_final-names.md (Quinn).
 * Who calls it: admin_publish_guide(), through cms_content_problems(). The form's side is
 * src/schemas/guideBlocks.ts and src/features/guides/components/staff/.
 */

/* ---------- The small checks every block shares ---------- */

/**
 * The needed words of one item, and the links in every text it holds.
 *
 * @param item - a block, a card, a mark or another part of a guide
 * @param place - where it stands, ending in a dot, for example "steps.2.blocks.1."
 * @param needed_words - the names of the texts it can't go without
 * @returns the problems, for example {steps.2.blocks.1.scene:empty}
 */
create or replace function public.cms_guide_word_problems(item jsonb, place text, needed_words text[])
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  problems text[] := array[]::text[];
  word_name text;
  word_value jsonb;
begin
  -- Step 1: each needed text is there. There is no longest length (null).
  foreach word_name in array needed_words loop
    problems := problems || public.cms_text_problem(item ->> word_name, place || word_name, null);
    if coalesce(jsonb_typeof(item -> word_name), 'null') not in ('string', 'null') then
      problems := problems || (place || word_name || ':invalid');
    end if;
  end loop;
  -- Step 2: a link to one of our own pages must lead somewhere, in needed and optional texts alike.
  if jsonb_typeof(item) = 'object' then
    for word_name, word_value in select key, value from jsonb_each(item) loop
      if jsonb_typeof(word_value) = 'string' then
        problems := problems || public.cms_link_problems(word_value #>> '{}', null, place || word_name);
      end if;
    end loop;
  end if;
  return array_remove(problems, null);
end;
$$;
comment on function public.cms_guide_word_problems(jsonb, text, text[]) is
  'Internal: the needed texts and the links of one part of a guide (S1-E11-125).';

/**
 * A list of items, such as the cards of a scenes block: enough of them, each with its needed words.
 *
 * @param items - the list, or null when it was left out
 * @param place - the list's place without a dot, for example "steps.2.blocks.1.cards"
 * @param fewest - the smallest number of items; 0 for an optional list
 * @param needed_words - the texts every item needs
 * @returns the problems; an item is named by its number, counted from 1 ("….cards.2.scene:empty")
 */
create or replace function public.cms_guide_list_problems(items jsonb, place text, fewest integer, needed_words text[])
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  problems text[] := array[]::text[];
  item jsonb;
  item_number integer := 0;
begin
  -- Step 1: a list with enough items.
  if coalesce(jsonb_typeof(items), 'null') <> 'array' then
    if fewest = 0 and coalesce(jsonb_typeof(items), 'null') = 'null' then return problems; end if;
    return array[place || ':too_few'];
  end if;
  if jsonb_array_length(items) < fewest then
    problems := problems || (place || ':too_few');
  end if;
  -- Step 2: each item's words.
  for item in select value from jsonb_array_elements(items) loop
    item_number := item_number + 1;
    problems := problems || public.cms_guide_word_problems(item, place || '.' || item_number || '.', needed_words);
  end loop;
  return problems;
end;
$$;
comment on function public.cms_guide_list_problems(jsonb, text, integer, text[]) is
  'Internal: a list inside a guide has enough items, each with its needed texts (S1-E11-125).';

/**
 * A list of plain texts: the questions of a checklist or the rules of the exercise.
 *
 * @param texts - the list, or null when it was left out
 * @param place - the list's place without a dot, for example "tryIt.rules"
 * @param is_needed - false when the list may be left out
 * @returns the problems; two texts at least, none empty
 */
create or replace function public.cms_guide_text_list_problems(texts jsonb, place text, is_needed boolean)
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  problems text[] := array[]::text[];
  one_text jsonb;
  text_number integer := 0;
begin
  if not is_needed and coalesce(jsonb_typeof(texts), 'null') = 'null' then return problems; end if;
  if coalesce(jsonb_typeof(texts), 'null') <> 'array' then return array[place || ':too_few']; end if;
  if jsonb_array_length(texts) < 2 then problems := problems || (place || ':too_few'); end if;
  for one_text in select value from jsonb_array_elements(texts) loop
    text_number := text_number + 1;
    problems := problems
      || public.cms_text_problem(one_text #>> '{}', place || '.' || text_number, null)
      || public.cms_link_problems(one_text #>> '{}', null, place || '.' || text_number);
  end loop;
  return array_remove(problems, null);
end;
$$;
comment on function public.cms_guide_text_list_problems(jsonb, text, boolean) is
  'Internal: a list of two or more plain texts inside a guide (S1-E11-125).';

/**
 * The points of a line in time; the same shape in a block, in a scene card and in the exercise.
 *
 * @param time_points - the list, or null when it was left out
 * @param place - the list's place without a dot
 * @param fewest - 2 for the block itself, 0 where the points are optional
 * @returns the problems; a point that stands out needs a title, because the title is what stands out
 */
create or replace function public.cms_guide_time_point_problems(time_points jsonb, place text, fewest integer)
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  problems text[] := public.cms_guide_list_problems(time_points, place, fewest, array['line']);
  point jsonb;
  point_number integer := 0;
begin
  if coalesce(jsonb_typeof(time_points), 'null') <> 'array' then return problems; end if;
  for point in select value from jsonb_array_elements(time_points) loop
    point_number := point_number + 1;
    if point -> 'standsOut' = 'true'::jsonb then
      problems := problems || public.cms_text_problem(point ->> 'title', place || '.' || point_number || '.title', null);
    end if;
  end loop;
  return array_remove(problems, null);
end;
$$;
comment on function public.cms_guide_time_point_problems(jsonb, text, integer) is
  'Internal: the points of a line in time inside a guide (S1-E11-125).';

/**
 * The marks on a scene: each marks one phrase, which stands in the scene exactly once, letter for
 * letter. Otherwise the page could not know what to mark.
 *
 * @param scene - the scene's text
 * @param marks - the list of {phrase, note}, or null when it was left out
 * @param place - the list's place without a dot
 * @param fewest - 1 for a marked scene, 0 for a scene card
 * @returns the problems: phrase_not_found, phrase_twice, phrase_signs (bold or italic signs in it)
 */
create or replace function public.cms_guide_phrase_problems(scene text, marks jsonb, place text, fewest integer)
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  problems text[] := public.cms_guide_list_problems(marks, place, fewest, array['phrase', 'note']);
  phrase text;
  mark_number integer := 0;
  times_found integer;
begin
  if coalesce(jsonb_typeof(marks), 'null') <> 'array' then return problems; end if;
  for phrase in select value ->> 'phrase' from jsonb_array_elements(marks) loop
    mark_number := mark_number + 1;
    -- An empty phrase is already named above.
    continue when phrase is null or btrim(phrase) = '';
    times_found := (length(coalesce(scene, '')) - length(replace(coalesce(scene, ''), phrase, ''))) / length(phrase);
    problems := problems || case
      when phrase ~ '[*_]' then place || '.' || mark_number || '.phrase:phrase_signs'
      when times_found = 0 then place || '.' || mark_number || '.phrase:phrase_not_found'
      when times_found > 1 then place || '.' || mark_number || '.phrase:phrase_twice'
    end;
  end loop;
  return array_remove(problems, null);
end;
$$;
comment on function public.cms_guide_phrase_problems(text, jsonb, text, integer) is
  'Internal: every marked phrase stands in its scene exactly once (S1-E11-125).';

/**
 * A picture and its words for people who can't see it (WCAG 2.2, 1.1.1).
 *
 * @param holder - the part of the guide that holds the fields
 * @param place - its place, ending in a dot, or empty for the guide itself
 * @param alt_name - the name of the field with the words: "altText" or "pictureAlt"
 * @param is_needed - false when the picture may be left out
 * @returns the problems; a picture is a file name in public/guides/ with its width and height
 */
create or replace function public.cms_guide_picture_problems(holder jsonb, place text, alt_name text, is_needed boolean)
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  picture jsonb := holder -> 'picture';
begin
  if coalesce(jsonb_typeof(picture), 'null') = 'null' then
    if not is_needed then return array[]::text[]; end if;
    return array_remove(array[place || 'picture:empty', public.cms_text_problem(holder ->> alt_name, place || alt_name, null)], null);
  end if;
  return array_remove(array[
    case when coalesce(picture ->> 'file', '') !~ '^[a-z0-9][a-z0-9-]*\.(webp|avif|png|jpg|svg)$'
      then place || 'picture.file:invalid' end,
    case when coalesce(picture ->> 'width', '') !~ '^[1-9][0-9]{0,4}$' then place || 'picture.width:invalid' end,
    case when coalesce(picture ->> 'height', '') !~ '^[1-9][0-9]{0,4}$' then place || 'picture.height:invalid' end,
    public.cms_text_problem(holder ->> alt_name, place || alt_name, null)
  ], null);
end;
$$;
comment on function public.cms_guide_picture_problems(jsonb, text, text, boolean) is
  'Internal: a guide picture has a file, a size and a description (S1-E11-125).';

/* ---------- The six blocks ---------- */

/**
 * A picture with marks: the picture, its caption and the points on it.
 *
 * @param block - the block
 * @param place - its place, ending in a dot
 * @returns the problems; a point stands at x and y from 0 to 100, counted from the top left
 */
create or replace function public.cms_guide_picture_block_problems(block jsonb, place text)
returns text[] language sql stable security definer set search_path = '' as $$
  select public.cms_guide_picture_problems(block, place, 'altText', true)
    || public.cms_guide_word_problems(block, place, array['caption'])
    || public.cms_guide_list_problems(block -> 'marks', place || 'marks', 0, array['title', 'note'])
    || array(
      select place || 'marks.' || marks.mark_number || '.' || sides.side || ':invalid'
      from jsonb_array_elements(
        case when jsonb_typeof(block -> 'marks') = 'array' then block -> 'marks' else '[]'::jsonb end
      ) with ordinality as marks (mark, mark_number)
      cross join (values ('x'), ('y')) as sides (side)
      where case when jsonb_typeof(marks.mark -> sides.side) = 'number'
        then (marks.mark ->> sides.side)::numeric not between 0 and 100 else true end
      order by marks.mark_number, sides.side
    );
$$;
comment on function public.cms_guide_picture_block_problems(jsonb, text) is
  'Internal: the block "pictureWithMarks" of a guide (S1-E11-125).';

/**
 * Scenes: two or more cards beside each other, such as a scene before and after a repair.
 *
 * @param block - the block
 * @param place - its place, ending in a dot
 * @returns the problems of the block and of each card
 */
create or replace function public.cms_guide_scenes_problems(block jsonb, place text)
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  problems text[] := public.cms_guide_word_problems(block, place, array[]::text[])
    || public.cms_guide_list_problems(block -> 'cards', place || 'cards', 2, array['title', 'scene']);
  card jsonb;
  card_place text;
  card_number integer := 0;
begin
  if coalesce(jsonb_typeof(block -> 'cards'), 'null') <> 'array' then return problems; end if;
  for card in select value from jsonb_array_elements(block -> 'cards') loop
    card_number := card_number + 1;
    card_place := place || 'cards.' || card_number || '.';
    problems := problems
      || public.cms_guide_time_point_problems(card -> 'timePoints', card_place || 'timePoints', 0)
      || public.cms_guide_phrase_problems(card ->> 'scene', card -> 'marks', card_place || 'marks', 0);
  end loop;
  return problems;
end;
$$;
comment on function public.cms_guide_scenes_problems(jsonb, text) is
  'Internal: the block "scenes" of a guide and its cards (S1-E11-125).';

/**
 * The blocks of one step.
 *
 * @param blocks - the step's list, or null when it has none
 * @param place - the list's place without a dot, for example "steps.2.blocks"
 * @returns the problems, each named by its place, for example "steps.2.blocks.1.cards.2.scene:empty"
 */
create or replace function public.cms_guide_block_problems(blocks jsonb, place text)
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  problems text[] := array[]::text[];
  block jsonb;
  block_place text;
  block_number integer := 0;
begin
  -- Step 1: a step without blocks is a step as it always was.
  if coalesce(jsonb_typeof(blocks), 'null') = 'null' then return problems; end if;
  if jsonb_typeof(blocks) <> 'array' then return array[place || ':invalid']; end if;
  for block in select value from jsonb_array_elements(blocks) loop
    block_number := block_number + 1;
    block_place := place || '.' || block_number || '.';
    -- Step 2: where the block stands: after a paragraph, 0 for before the text, or left out.
    if coalesce(block ->> 'afterParagraph', '0') !~ '^[0-9]{1,3}$' then
      problems := problems || (block_place || 'afterParagraph:invalid');
    end if;
    -- Step 3: the fields of its type.
    problems := problems || case coalesce(block ->> 'type', '')
      when 'pictureWithMarks' then public.cms_guide_picture_block_problems(block, block_place)
      when 'scenes' then public.cms_guide_scenes_problems(block, block_place)
      when 'markedScene' then public.cms_guide_word_problems(block, block_place, array['scene'])
        || public.cms_guide_phrase_problems(block ->> 'scene', block -> 'marks', block_place || 'marks', 1)
      when 'filledCard' then public.cms_guide_word_problems(block, block_place, array['name'])
        || public.cms_guide_list_problems(block -> 'rows', block_place || 'rows', 2, array['label', 'text'])
      when 'lineInTime' then public.cms_guide_time_point_problems(block -> 'timePoints', block_place || 'timePoints', 2)
      when 'checklist' then public.cms_guide_text_list_problems(block -> 'questions', block_place || 'questions', true)
      else array[block_place || 'type:unknown']
    end;
  end loop;
  return array_remove(problems, null);
end;
$$;
comment on function public.cms_guide_block_problems(jsonb, text) is
  'Internal: what is missing or wrong in the visual blocks of a guide step (S1-E11-125).';

/* ---------- A translation has the same blocks as the English guide, with every word ---------- */

/**
 * The places where English has words and the translation has none.
 *
 * It follows cms_is_fully_translated(), which only answers yes or no: a guide it says no to shows in
 * English. The search fields and the settings of a guide (picks, related, reviewBy) hold no words.
 *
 * @param translation - the translated part
 * @param english - the same part of the English guide
 * @param place - where it stands, without a dot; empty for the whole guide
 * @returns the problems, for example {steps.2.blocks.1.question:empty}
 */
create or replace function public.cms_guide_missing_words(translation jsonb, english jsonb, place text)
returns text[] language plpgsql immutable set search_path = '' as $$
declare
  parts_without_words constant text[] := array['search', 'footerNote', 'picks', 'related', 'reviewBy'];
  prefix text := case when place = '' then '' else place || '.' end;
begin
  -- Step 1: one text.
  if jsonb_typeof(english) = 'string' then
    if btrim(english #>> '{}') = '' or (jsonb_typeof(translation) = 'string' and btrim(translation #>> '{}') <> '') then
      return array[]::text[];
    end if;
    return array[place || ':empty'];
  end if;
  -- Step 2: an object, field by field.
  if jsonb_typeof(english) = 'object' then
    return array(
      select missing
      from jsonb_each(english) with ordinality as fields (name, english_value, field_number)
      cross join lateral unnest(public.cms_guide_missing_words(
        case when jsonb_typeof(translation) = 'object' then translation -> fields.name end,
        fields.english_value, prefix || fields.name)) with ordinality as found (missing, missing_number)
      where fields.name <> all (parts_without_words)
      order by fields.field_number, found.missing_number
    );
  end if;
  -- Step 3: a list, item by item, counted from 1.
  if jsonb_typeof(english) = 'array' then
    return array(
      select missing
      from jsonb_array_elements(english) with ordinality as items (english_value, item_number)
      cross join lateral unnest(public.cms_guide_missing_words(
        case when jsonb_typeof(translation) = 'array' then translation -> (items.item_number - 1)::integer end,
        items.english_value, prefix || items.item_number)) with ordinality as found (missing, missing_number)
      order by items.item_number, found.missing_number
    );
  end if;
  -- Step 4: numbers and switches are settings, not words.
  return array[]::text[];
end;
$$;
comment on function public.cms_guide_missing_words(jsonb, jsonb, text) is
  'Internal: the words a guide has in English and lacks in a translation, by place (S1-E11-125).';

/**
 * What stops a guide in another language: blocks that differ from the English ones, or missing words.
 *
 * @param translation - the guide in the other language
 * @param english - the English guide it goes live beside, or null while there is none
 * @returns the problems; steps.<number>.blocks:not_like_english when the number, the order or the
 *   types of the blocks differ
 */
create or replace function public.cms_guide_translation_problems(translation jsonb, english jsonb)
returns text[] language plpgsql immutable set search_path = '' as $$
declare
  problems text[];
begin
  -- Step 1: nothing to compare with.
  if english is null then return array[]::text[]; end if;
  -- Step 2: the types of the blocks of each step, side by side.
  select coalesce(array_agg('steps.' || step_number || '.blocks:not_like_english' order by step_number), array[]::text[])
  into problems
  from generate_series(1, greatest(
    jsonb_array_length(jsonb_path_query_array(translation, '$.steps[*]')),
    jsonb_array_length(jsonb_path_query_array(english, '$.steps[*]')))) as steps (step_number)
  -- A step that is missing on one side has no blocks there, the same as a step without any.
  where coalesce(jsonb_path_query_array(translation -> 'steps' -> (step_number - 1), '$.blocks[*].type'), '[]'::jsonb)
    <> coalesce(jsonb_path_query_array(english -> 'steps' -> (step_number - 1), '$.blocks[*].type'), '[]'::jsonb);
  if cardinality(problems) > 0 then return problems; end if;
  -- Step 3: the same blocks: every word that English has.
  return public.cms_guide_missing_words(translation, english, '');
end;
$$;
comment on function public.cms_guide_translation_problems(jsonb, jsonb) is
  'Internal: a translated guide has the blocks and the words of the live English guide (S1-E11-125).';

revoke all on function public.cms_guide_word_problems(jsonb, text, text[]) from public, anon, authenticated;
revoke all on function public.cms_guide_list_problems(jsonb, text, integer, text[]) from public, anon, authenticated;
revoke all on function public.cms_guide_text_list_problems(jsonb, text, boolean) from public, anon, authenticated;
revoke all on function public.cms_guide_time_point_problems(jsonb, text, integer) from public, anon, authenticated;
revoke all on function public.cms_guide_phrase_problems(text, jsonb, text, integer) from public, anon, authenticated;
revoke all on function public.cms_guide_picture_problems(jsonb, text, text, boolean) from public, anon, authenticated;
revoke all on function public.cms_guide_picture_block_problems(jsonb, text) from public, anon, authenticated;
revoke all on function public.cms_guide_scenes_problems(jsonb, text) from public, anon, authenticated;
revoke all on function public.cms_guide_block_problems(jsonb, text) from public, anon, authenticated;
revoke all on function public.cms_guide_missing_words(jsonb, jsonb, text) from public, anon, authenticated;
revoke all on function public.cms_guide_translation_problems(jsonb, jsonb) from public, anon, authenticated;

/* ---------- The checks that were there already ---------- */

/**
 * What stops a guide from being published. Changed here: no limit on the intro and the line under the
 * title, 99 minutes instead of 30, and the picture at the top.
 */
create or replace function public.cms_guide_problems(body jsonb)
returns text[] language plpgsql stable security definer set search_path = '' as $_$
declare
  problems text[] := array[]::text[];
begin
  -- Step 1: the words: title, card line and intro. Only the title and the card line have a longest
  -- length, because cards, link pictures and search results cut them (S1-E11-125).
  problems := problems
    || public.cms_text_problem(body ->> 'title', 'title', 80)
    || public.cms_text_problem(body ->> 'summary', 'summary', 140)
    || public.cms_text_problem(body ->> 'intro', 'intro', null)
    || public.cms_link_problems(body ->> 'intro', null, 'intro');
  -- Step 2: where it sits: a live area, a level, its place in the area and its reading minutes.
  if not exists (
    select 1 from public.cms_live_versions('guide_area') as areas
    where areas.entry_key = body ->> 'area' and areas.entry_key <> 'home'
  ) then
    problems := problems || 'area:unknown'::text;
  end if;
  if coalesce(body ->> 'level', '') not in ('first_steps', 'going_further') then
    problems := problems || 'level:empty'::text;
  end if;
  if coalesce(body ->> 'order', '') !~ '^[0-9]{1,3}$' then
    problems := problems || 'order:invalid'::text;
  end if;
  if coalesce(body ->> 'minutes', '') !~ '^[0-9]{1,2}$' or (body ->> 'minutes')::integer not between 1 and 99 then
    problems := problems || 'minutes:invalid'::text;
  end if;
  -- Step 3: a live author (a real person, never a made-up one; spec, search research).
  if not exists (
    select 1 from public.cms_live_versions('guide_author') as authors
    where authors.entry_key = body ->> 'author'
  ) then
    problems := problems || 'author:unknown'::text;
  end if;
  -- Step 4: the picture at the top (optional), the steps, the optional parts and the search fields.
  problems := problems || public.cms_guide_picture_problems(body, '', 'pictureAlt', false)
    || public.cms_guide_steps_problems(body -> 'steps')
    || public.cms_guide_extra_problems(body)
    || public.cms_search_problems(body -> 'search');
  return array_remove(problems, null);
end;
$_$;

/** A guide's steps. Changed here: any number of steps, any length, and the blocks of each step. */
create or replace function public.cms_guide_steps_problems(steps jsonb)
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  problems text[] := array[]::text[];
  step jsonb;
  place integer := 0;
begin
  -- Step 1: a list of one or more steps.
  if steps is null or jsonb_typeof(steps) <> 'array' or jsonb_array_length(steps) = 0 then
    return array['steps:empty'];
  end if;
  -- Step 2: each step's heading, body and blocks, of any length.
  for step in select value from jsonb_array_elements(steps) loop
    place := place + 1;
    problems := problems
      || public.cms_text_problem(step ->> 'heading', 'steps.' || place || '.heading', null)
      || public.cms_text_problem(step ->> 'body', 'steps.' || place || '.body', null)
      || public.cms_link_problems(step ->> 'body', null, 'steps.' || place || '.body')
      || public.cms_guide_block_problems(step -> 'blocks', 'steps.' || place || '.blocks');
  end loop;
  return array_remove(problems, null);
end;
$$;
comment on function public.cms_guide_steps_problems(jsonb) is
  'Internal: a guide''s numbered steps, each with a heading, a body and its visual blocks (GUIDES-1, S1-E11-125).';

/**
 * A guide's example, exercise, next guides and review day. Changed here: no limits, 99 minutes, and
 * the new optional parts of the example and the exercise.
 */
create or replace function public.cms_guide_extra_problems(body jsonb)
returns text[] language plpgsql stable security definer set search_path = '' as $_$
declare
  problems text[] := array[]::text[];
begin
  -- Step 1: a classic example, when there is one: the book, its author and the lines about it.
  if body ? 'example' and jsonb_typeof(body -> 'example') = 'object' then
    problems := problems
      || public.cms_guide_word_problems(body -> 'example', 'example.', array['title', 'author', 'text'])
      || public.cms_guide_picture_problems(body -> 'example', 'example.', 'pictureAlt', false);
  end if;
  -- Step 2: "Try it" is required, with or without the parts of a challenge (rules, points in time).
  -- The apps can't read a guide without tryIt.text, so that text is always needed (S1-E11-125).
  problems := problems
    || public.cms_guide_word_problems(body -> 'tryIt', 'tryIt.', array['title', 'text'])
    || public.cms_guide_text_list_problems(body -> 'tryIt' -> 'rules', 'tryIt.rules', false)
    || public.cms_guide_time_point_problems(body -> 'tryIt' -> 'timePoints', 'tryIt.timePoints', 0);
  if coalesce(body -> 'tryIt' ->> 'minutes', '') !~ '^[0-9]{1,2}$'
    or (body -> 'tryIt' ->> 'minutes')::integer not between 1 and 99 then
    problems := problems || 'tryIt.minutes:invalid'::text;
  end if;
  -- Step 3: up to three related guides, by address.
  if body ? 'related' and (jsonb_typeof(body -> 'related') <> 'array' or jsonb_array_length(body -> 'related') > 3) then
    problems := problems || 'related:invalid'::text;
  end if;
  -- Step 4: the date the guide is next checked (the "Due for review" tab, GUIDES-4).
  if coalesce(body ->> 'reviewBy', '') !~ '^\d{4}-\d{2}-\d{2}$' then
    problems := problems || 'reviewBy:empty'::text;
  end if;
  return array_remove(problems, null);
end;
$_$;

/** What stops any page from being published. Added here: the check of a translated guide, at the end. */
create or replace function public.cms_content_problems(version_row public.cms_versions)
returns text[] language plpgsql stable security definer set search_path = '' as $$
declare
  body jsonb := version_row.content;
  problems text[] := array[]::text[];
  notice_languages text[];
  language text;
begin
  if version_row.content_kind = 'home_page' then
    -- A home page: its own fields, then its search fields (S1-E11-37).
    problems := public.cms_home_page_problems(body) || public.cms_search_problems(body -> 'search');
    -- The underlined word is no longer drawn and the editor no longer shows it (LOGO-2; Robert,
    -- 11 Nov 2026), so a page written from nothing (a new language) has none: not a problem.
    problems := array_remove(problems, 'underlinedWord:not_in_headline');
  elsif version_row.content_kind = 'question' then
    -- A question: the question, the answer (safe Markdown) and where it shows.
    problems := problems || public.cms_text_problem(body ->> 'question', 'question', 160)
      || public.cms_text_problem(body ->> 'answer', 'answer', 1500)
      || public.cms_link_problems(body ->> 'answer', version_row.market_code, 'answer');
    if coalesce(body ->> 'showOn', '') not in ('home', 'help', 'both') then problems := problems || 'showOn:empty'::text; end if;
  elsif version_row.content_kind = 'help_page' then
    -- A help page: its title, section and body (safe Markdown), then its search fields.
    problems := problems || public.cms_text_problem(body ->> 'title', 'title', 80)
      || public.cms_text_problem(body ->> 'section', 'section', 40)
      || public.cms_text_problem(body ->> 'body', 'body', 20000)
      || public.cms_link_problems(body ->> 'body', version_row.market_code, 'body')
      || public.cms_search_problems(body -> 'search');
  elsif version_row.content_kind in ('guide', 'guide_area', 'guide_author') then
    -- A writing guide, a guide area or a guide author (GUIDES-1): their own fields.
    problems := public.cms_guide_kind_problems(version_row.content_kind, body);
  else
    -- A notice: a country's notice needs the text in every language of that country (S1-E11-10
    -- criterion 2); a shared notice needs English, and any other language only fits the length.
    if version_row.market_code is null then
      problems := problems || public.cms_text_problem(body -> 'texts' ->> 'en', 'texts.en', 120);
      select array_agg(languages.code order by languages.code) into notice_languages
      from public.languages where languages.is_interface and languages.code <> 'en';
      foreach language in array coalesce(notice_languages, array[]::text[]) loop
        if char_length(coalesce(body -> 'texts' ->> language, '')) > 120 then
          problems := problems || ('texts.' || language || ':too_long');
        end if;
      end loop;
    else
      select markets.languages into notice_languages from public.markets where markets.country_code = version_row.market_code;
      foreach language in array coalesce(notice_languages, array[]::text[]) loop
        problems := problems || public.cms_text_problem(body -> 'texts' ->> language, 'texts.' || language, 120);
      end loop;
    end if;
    if coalesce(body ->> 'noticeType', '') not in ('news', 'contest', 'important') then problems := problems || 'noticeType:empty'::text; end if;
    if coalesce(body ->> 'showOn', '') not in ('all', 'home') then problems := problems || 'showOn:empty'::text; end if;
    if coalesce(body ->> 'link', '') <> '' then
      problems := problems || public.cms_link_problems('](' || (body ->> 'link') || ')', version_row.market_code, 'link');
    end if;
  end if;
  problems := array_remove(problems, null);
  -- LOCALISE-1: a translation of the shared page may leave fields empty once there is an English
  -- page to fill them from.
  if version_row.market_code is null and version_row.language_code is not null
    and version_row.language_code <> 'en'
    and exists (
      select 1 from public.cms_versions as english
      where english.content_kind = version_row.content_kind and english.entry_key = version_row.entry_key
        and english.market_code is null and english.language_code = 'en' and not english.is_removal
    ) then
    problems := array(select problem from unnest(problems) as listed (problem) where problem not like '%:empty');
  end if;
  -- S1-E11-125: a guide in another language has the blocks and every word of the English guide that is
  -- live on the day it goes live, so both can be scheduled for the same day. Each missing word is
  -- named, because a guide that lacks one would show in English.
  if version_row.content_kind = 'guide' and version_row.language_code <> 'en' then
    problems := problems || public.cms_guide_translation_problems(body, (
      select case when not english.is_removal then english.content end
      from public.cms_versions as english
      where english.content_kind = 'guide' and english.entry_key = version_row.entry_key
        and english.language_code = 'en' and english.market_code is null and english.status = 'published'
        and english.show_from <= greatest(coalesce(version_row.show_from, public.romania_today()), public.romania_today())
      order by english.show_from desc, english.published_at desc
      limit 1
    ));
  end if;
  return problems;
end;
$$;
