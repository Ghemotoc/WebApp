-- Database tests for the visual blocks of the writing guides (story S1-E11-125).
-- What it proves:
-- - each of the six blocks publishes when it is complete, and is refused with the place of each
--   missing part when it is not;
-- - a marked phrase stands in its scene exactly once, with no bold or italic signs in it;
-- - no text of a guide has a word limit (a step of 5,000 characters, a guide of 12 steps), while the
--   title and the card line keep theirs;
-- - a guide without blocks still publishes, and a guide with blocks still has tryIt.text, without
--   which it would vanish from the apps;
-- - a guide in another language needs the same blocks as the English one and every word it has.
begin;

create extension if not exists pgtap with schema extensions;

select plan(27);

-- Start from no guides at all; the rollback at the end brings them back.
delete from public.cms_versions where content_kind in ('guide', 'guide_area', 'guide_author');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- A complete guide without blocks, as every guide was before this story.
create function pg_temp.plain_guide() returns jsonb language sql as $$
  select '{"title": "Keeping a character consistent", "summary": "Small slips, and how to find them.",
    "area": "characters", "level": "first_steps", "order": 1, "minutes": 5, "author": "robert",
    "intro": "Readers notice.", "steps": [{"heading": "Write it down", "body": "Two lines are enough."}],
    "tryIt": {"title": "Find the slips", "text": "Read both scenes.", "minutes": 10},
    "related": [], "reviewBy": "2027-05-28"}'::jsonb;
$$;
-- The same guide with one block in its first step.
create function pg_temp.with_block(block jsonb) returns jsonb language sql as $$
  select jsonb_set(pg_temp.plain_guide(), '{steps,0,blocks}', jsonb_build_array(block));
$$;
-- Saves and publishes a guide as the signed-in admin: the list of fields to fix, or 'published'.
create function pg_temp.publish(content jsonb, language text default 'en') returns text language plpgsql as $$
declare
  raised_hint text;
begin
  perform public.admin_publish_guide(public.admin_save_guide_draft('guide', 'consistent', language, content));
  return 'published';
exception when check_violation then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return raised_hint;
end;
$$;
grant execute on all functions in schema pg_temp to authenticated;

-- The admin publishes the area and the author a guide needs.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_publish_guide(public.admin_save_guide_draft('guide_area', 'characters', 'en',
  '{"title": "Characters", "summary": "People on the page.", "order": 1}'::jsonb));
select public.admin_publish_guide(public.admin_save_guide_draft('guide_author', 'robert', 'en',
  '{"name": "Robert", "role": "Founder", "bio": "Wrote the first guides."}'::jsonb));

/* ---------- No word limit, and the guides that are live today ---------- */

select is(pg_temp.publish(pg_temp.plain_guide()), 'published', 'a guide without blocks still publishes');
select is(pg_temp.publish(pg_temp.plain_guide() || jsonb_build_object(
    'intro', repeat('Long. ', 1000), 'subtitle', repeat('Long. ', 100), 'minutes', 60,
    'tryIt', jsonb_build_object('title', repeat('Long ', 40), 'text', repeat('Long. ', 1000), 'minutes', 90),
    'example', jsonb_build_object('title', repeat('Long ', 40), 'author', repeat('Long ', 40), 'text', repeat('Long. ', 1000)),
    'steps', jsonb_build_array(jsonb_build_object('heading', repeat('Long ', 60), 'body', repeat('Long. ', 1000))))),
  'published', 'no text inside a guide has a limit: a step of 6,000 characters publishes');
select is(pg_temp.publish(jsonb_set(pg_temp.plain_guide(), '{steps}',
    (select jsonb_agg(pg_temp.plain_guide() -> 'steps' -> 0) from generate_series(1, 12)))),
  'published', 'a guide of 12 steps publishes');
select is(pg_temp.publish(pg_temp.plain_guide() || jsonb_build_object('title', repeat('t', 81), 'summary', repeat('s', 141))),
  'title:too_long,summary:too_long', 'the title and the card line keep their limits');

/* ---------- The six blocks: complete, then with something missing ---------- */

select is(pg_temp.publish(pg_temp.with_block('{"type": "pictureWithMarks", "afterParagraph": 0,
    "picture": {"file": "holmes-watson.webp", "width": 1200, "height": 943}, "altText": "Two men on a train.",
    "caption": "Holmes and Watson", "marks": [{"x": 20, "y": 41.5, "title": "The cap", "note": "Not in the book."}]}')),
  'published', 'a picture with marks publishes');
select is(pg_temp.publish(pg_temp.with_block('{"type": "pictureWithMarks", "caption": "",
    "picture": {"file": "../secret.webp", "width": 0, "height": 943}, "marks": [{"x": 101, "title": "The cap", "note": "n"}]}')),
  'steps.1.blocks.1.picture.file:invalid,steps.1.blocks.1.picture.width:invalid,steps.1.blocks.1.altText:empty,'
  || 'steps.1.blocks.1.caption:empty,steps.1.blocks.1.marks.1.x:invalid,steps.1.blocks.1.marks.1.y:invalid',
  'a picture needs a file name, a size, a description and a caption, and a mark its place on it');

select is(pg_temp.publish(pg_temp.with_block('{"type": "scenes", "question": "What changed?", "cards": [
    {"title": "Chapter 2", "scene": "She had gray eyes.", "source": "A draft", "timePoints": [{"line": "Monday"}]},
    {"title": "Chapter 10", "scene": "The salt stung her brown eyes.", "lineBefore": "Later", "crossedOutLine": "Old line",
     "marks": [{"phrase": "brown eyes", "note": "They were gray."}]}]}')),
  'published', 'scenes publish');
select is(pg_temp.publish(pg_temp.with_block('{"type": "scenes", "cards": [{"title": "Chapter 2"}]}')),
  'steps.1.blocks.1.cards:too_few,steps.1.blocks.1.cards.1.scene:empty', 'scenes need two cards, each with a scene');

select is(pg_temp.publish(pg_temp.with_block('{"type": "markedScene", "scene": "He was 13, and tall.",
    "marks": [{"phrase": "13, and tall", "note": "A fact."}]}')),
  'published', 'a marked scene publishes');
select is(pg_temp.publish(pg_temp.with_block('{"type": "markedScene", "scene": "He was 13. Yes, he **was** 13.",
    "marks": [{"phrase": "14", "note": "n"}, {"phrase": "13", "note": "n"}, {"phrase": "**was**", "note": "n"}, {"phrase": "Yes"}]}')),
  'steps.1.blocks.1.marks.4.note:empty,steps.1.blocks.1.marks.1.phrase:phrase_not_found,'
  || 'steps.1.blocks.1.marks.2.phrase:phrase_twice,steps.1.blocks.1.marks.3.phrase:phrase_signs',
  'a phrase that is missing, stands twice or holds signs is named by its place');
select is(pg_temp.publish(pg_temp.with_block('{"type": "markedScene", "scene": "He was 13."}')),
  'steps.1.blocks.1.marks:too_few', 'a marked scene needs a mark');

select is(pg_temp.publish(pg_temp.with_block('{"type": "filledCard", "name": "Ines", "line": "16, from Cluj",
    "rows": [{"label": "Eyes", "text": "Gray", "chapter": "2"}, {"label": "Fear", "text": "Deep water"}]}')),
  'published', 'a filled card publishes');
select is(pg_temp.publish(pg_temp.with_block('{"type": "filledCard", "rows": [{"label": "Eyes"}]}')),
  'steps.1.blocks.1.name:empty,steps.1.blocks.1.rows:too_few,steps.1.blocks.1.rows.1.text:empty',
  'a card needs a name and two rows with words');

select is(pg_temp.publish(pg_temp.with_block('{"type": "lineInTime",
    "timePoints": [{"title": "Day 1", "line": "They meet.", "standsOut": true}, {"line": "They part."}]}')),
  'published', 'a line in time publishes');
select is(pg_temp.publish(pg_temp.with_block('{"type": "lineInTime", "timePoints": [{"line": "They meet.", "standsOut": true}]}')),
  'steps.1.blocks.1.timePoints:too_few,steps.1.blocks.1.timePoints.1.title:empty',
  'a line needs two points, and a point that stands out needs a title');

select is(pg_temp.publish(pg_temp.with_block('{"type": "checklist", "questions": ["Same eyes?", "Same age?"]}')),
  'published', 'a checklist publishes');
select is(pg_temp.publish(pg_temp.with_block('{"type": "checklist", "questions": [" "]}')),
  'steps.1.blocks.1.questions:too_few,steps.1.blocks.1.questions.1:empty', 'a checklist needs two questions with words');

select is(pg_temp.publish(pg_temp.with_block('{"type": "dance", "afterParagraph": "last"}')),
  'steps.1.blocks.1.afterParagraph:invalid,steps.1.blocks.1.type:unknown', 'an unknown block is refused');
select is(pg_temp.publish(pg_temp.with_block('{"type": "checklist", "questions": ["See [this](/guides/start/nowhere).", "Same age?"]}')),
  'steps.1.blocks.1.questions.1:broken_link:/guides/start/nowhere', 'a link inside a block must lead somewhere');

/* ---------- The exercise, the example and the picture at the top ---------- */

select is(pg_temp.publish(pg_temp.with_block('{"type": "checklist", "questions": ["Same eyes?", "Same age?"]}')
    #- '{tryIt,text}'),
  'tryIt.text:empty', 'a guide with blocks still needs tryIt.text, or it would vanish from the apps');
select is(pg_temp.publish(pg_temp.plain_guide() || '{
    "picture": {"file": "top.webp", "width": 1600, "height": 900}, "pictureAlt": "A desk.", "pictureCaption": "A desk",
    "example": {"title": "The Hound", "author": "Conan Doyle", "text": "Watch the leg.", "quote": "It hurts.",
      "picture": {"file": "hound.webp", "width": 600, "height": 900}, "pictureAlt": "A dog."},
    "tryIt": {"title": "Find the slips", "text": "Read both scenes.", "minutes": 10, "limit": "150 words",
      "rules": ["Two people.", "One room."], "timePoints": [{"line": "Morning"}], "question": "Who lies?",
      "sample": "She smiled.", "explanation": "The smile lies."}}'::jsonb),
  'published', 'the exercise, the example and the top picture take their new parts');
select is(pg_temp.publish(pg_temp.plain_guide() || '{"picture": {"file": "top.webp", "width": 1600, "height": 900},
    "tryIt": {"title": "Find the slips", "text": "Read.", "minutes": 100, "rules": ["Only one."]}}'::jsonb),
  'pictureAlt:empty,tryIt.rules:too_few,tryIt.minutes:invalid', 'a top picture needs a description, and rules come in twos');

/* ---------- Another language ---------- */

-- The live English guide these are compared with: a checklist, then a scene.
select is(pg_temp.publish(jsonb_set(pg_temp.plain_guide(), '{steps,0,blocks}', '[
    {"type": "checklist", "questions": ["Same eyes?", "Same age?"]},
    {"type": "scenes", "question": "What changed?", "cards": [{"title": "A", "scene": "One."}, {"title": "B", "scene": "Two."}]}]')),
  'published', 'the English guide goes live');
select is(pg_temp.publish(jsonb_set(pg_temp.plain_guide(), '{steps,0,blocks}', '[
    {"type": "scenes", "question": "Vad?", "cards": [{"title": "A", "scene": "Ett."}, {"title": "B", "scene": "Två."}]},
    {"type": "checklist", "questions": ["Samma ögon?", "Samma ålder?"]}]'), 'sv'),
  'steps.1.blocks:not_like_english', 'the same blocks in another order are refused');
select is(pg_temp.publish(jsonb_set(pg_temp.plain_guide(), '{steps,0,blocks}', '[
    {"type": "checklist", "questions": ["Samma ögon?", ""]},
    {"type": "scenes", "cards": [{"title": "A", "scene": "Ett."}, {"title": "B", "scene": "Två."}]}]'), 'sv'),
  'steps.1.blocks.1.questions.2:empty,steps.1.blocks.2.question:empty', 'each missing word is named by its place');
select is(pg_temp.publish(jsonb_set(pg_temp.plain_guide(), '{steps,0,blocks}', '[
    {"type": "checklist", "questions": ["Samma ögon?", "Samma ålder?"]},
    {"type": "scenes", "question": "Vad?", "cards": [{"title": "A", "scene": "Ett."}, {"title": "B", "scene": "Två."}]}]'), 'sv'),
  'published', 'a complete translation publishes');
select is((select language_code from public.published_guides('SE', 'sv')), 'sv',
  'and a Swedish visitor reads it in Swedish');

select * from finish();
rollback;
