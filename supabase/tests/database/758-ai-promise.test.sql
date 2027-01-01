-- Database test for the site's promise about AI (S1-E11-127; migration s1_e11_127_ai_promise).
-- What it proves: in all ten languages, the answer on Home and in Help is the new one with its link to
-- the Terms; /c/write and /c/where-to-post-your-writing ask the same question once and give the same
-- answer; the other questions stay; staff could publish both pages; and no text says too much.
-- Personas: none. Test data: none; reads only. Who runs it: CI's database job.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- What visitors read on Home and in Help, one row for each language.
create temporary table home_answers on commit drop as
select live.language_code, live.content from public.cms_live_versions('question') as live
where live.entry_key = 'ai-training';

-- The questions of the two landing pages, one row for each language and question.
create temporary table page_questions on commit drop as
select pages.slug, pages.page_type, languages.code, live.content as page_content,
  entries.entry ->> 'question' as question, entries.entry ->> 'answer' as answer, entries.position
from public.landing_pages as pages
cross join lateral public.landing_page_live_version(pages.id) as live
cross join lateral jsonb_array_elements(live.content -> 'blocks') as blocks (block)
cross join unnest(public.interface_language_codes()) as languages (code)
cross join lateral jsonb_array_elements(blocks.block -> languages.code -> 'items')
  with ordinality as entries (entry, position)
where pages.slug in ('write', 'where-to-post-your-writing')
  and blocks.block ->> 'id' in ('write-questions', 'where-questions');

-- The question about AI on /c/write, its last one, in each language.
create temporary table write_ai on commit drop as
select distinct on (code) code, question, answer from page_questions
where slug = 'write' order by code, position desc;

select is(
  (select content ->> 'answer' from home_answers where language_code = 'en'),
  'No, never. We don''t use your stories to train AI, and we never sell them or give them to anybody for that. We also tell AI crawlers, the programs that collect text from websites, to stay out of your chapters. The front page of a story stays open, with its title, blurb and tags, because that''s how readers find it. [Terms of use](/legal/terms)',
  'Home and Help give the new answer, with its link to the Terms');
select is(
  (select count(distinct content ->> 'answer')::integer from home_answers
   where content ->> 'answer' ~ '\]\(/legal/terms\)$' and length(content ->> 'answer') > 250),
  10, 'the answer is new in all ten languages and each one ends with the link to the Terms');
select is(
  (select count(*)::integer from home_answers
   where content ->> 'isLegal' = 'true' and content ->> 'showOn' = 'both'),
  10, 'the question keeps its legal mark and both its places');
select is(
  (select question || ' ' || left(answer, 51) from write_ai where code = 'en'),
  'Is my writing used to train AI? No, we never use your stories to train AI. The edit',
  'Write ends its questions with the one about AI');
select is(
  (select count(*)::integer from write_ai
   join page_questions on page_questions.slug = 'where-to-post-your-writing'
     and page_questions.code = write_ai.code and page_questions.question = write_ai.question
     and page_questions.answer = write_ai.answer),
  10, 'Where to post has the same question with the same answer in all ten languages');
select is(
  (select array_agg(distinct slug || ' ' || total::text order by slug || ' ' || total::text)
   from (select slug, code, count(*) as total from page_questions group by slug, code) as counted),
  array['where-to-post-your-writing 3', 'write 4'],
  'Write has one question more and Where to post has as many as before');
select is(
  (select string_agg(distinct slug, ', ') from page_questions
   where cardinality(public.landing_page_problems(page_type, page_content)) > 0),
  null, 'staff could publish both pages as they are');
select is(
  (select count(*)::integer from public.landing_pages as pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug in ('write', 'where-to-post-your-writing') and cardinality(live.languages) = 10),
  2, 'both pages are open in ten languages');
select is(
  (select string_agg(words.answer, ' / ') from (
     select content ->> 'answer' as answer from home_answers
     union all select answer from write_ai) as words
   where words.answer ~* '(blocked|blocat|blockera|blokker|blockiert|bloqué|bloquead|bloccat|AI-free|we don.t use AI[. ])'),
  null, 'no answer says that crawlers are blocked or that the site uses no AI');

select * from finish();
rollback;
