-- Load the writing prompts into a Supabase database (S1-E11-129).
--
-- Who runs it: the workflow "Load prompts" (.github/workflows/load-prompts.yml), from the
-- repository's root, after scripts/prompts/check-prompts.py found no problem; or a person, on a local
-- database: psql "$DATABASE" -v ON_ERROR_STOP=1 --file scripts/prompts/load-prompts.sql
-- What it reads: content/prompts/prompts.jsonl. A prompt is always text here, never a part of a
-- command: psql copies the file into a temporary table first.
-- What it writes: new prompts of the library, and changed words, topics and marks. Running it twice
-- changes nothing. It never deletes a prompt: "is_listed": false takes it off the pages, and the
-- stories written from it keep their tag. It never touches the prompt of a week or a campaign.
-- What can go wrong: any error undoes the whole run, because it is one transaction.

\set ON_ERROR_STOP on
set statement_timeout = '5min';
begin;
-- One load at a time, whoever starts it.
select pg_advisory_xact_lock(hashtext('load-prompts')) as waited \gset

-- Step 1: the file, one JSON object a line. Signs that no line holds stand for the quote and the comma.
create temporary table loaded_lines (prompt jsonb) on commit drop;
\copy loaded_lines from 'content/prompts/prompts.jsonl' with (format csv, quote e'\x01', delimiter e'\x02')
create temporary table loaded_prompts on commit drop as
select (prompt ->> 'number')::integer as library_number, prompt ->> 'kind' as writing_kind,
  prompt ->> 'topic' as topic, (prompt ->> 'is_first_view')::boolean as is_first_view,
  (prompt ->> 'is_listed')::boolean as is_listed, prompt -> 'names' as tag_names,
  prompt -> 'words' ->> 'en' as prompt_en, prompt -> 'words' ->> 'ro' as prompt_ro,
  (prompt -> 'words') - array['en', 'ro'] as other_words
from loaded_lines;

-- Step 2: the prompts that are there already and say something else now.
update public.writing_prompts as known
set writing_kind = loaded.writing_kind, topic = loaded.topic, is_first_view = loaded.is_first_view,
  is_listed = loaded.is_listed, tag_names = loaded.tag_names, prompt_en = loaded.prompt_en,
  prompt_ro = loaded.prompt_ro, other_words = loaded.other_words
from loaded_prompts as loaded
where known.library_number = loaded.library_number
  and (known.writing_kind, known.topic, known.is_first_view, known.is_listed, known.tag_names,
       known.prompt_en, known.prompt_ro, known.other_words)
    is distinct from (loaded.writing_kind, loaded.topic, loaded.is_first_view, loaded.is_listed,
                      loaded.tag_names, loaded.prompt_en, loaded.prompt_ro, loaded.other_words);

-- Step 3: the new ones. They show from today on.
insert into public.writing_prompts (prompt_kind, starts_on, library_number, writing_kind, topic,
  is_first_view, is_listed, tag_names, prompt_en, prompt_ro, other_words)
select 'library', public.romania_today(), loaded.library_number, loaded.writing_kind, loaded.topic,
  loaded.is_first_view, loaded.is_listed, loaded.tag_names, loaded.prompt_en, loaded.prompt_ro,
  loaded.other_words
from loaded_prompts as loaded
where not exists (select 1 from public.writing_prompts as known
                  where known.library_number = loaded.library_number)
order by loaded.library_number;
commit;
-- Postgres learns how many rows the table holds, so the pages stay fast.
analyze public.writing_prompts;

-- Step 4: what the database holds now.
select count(*) as prompts, count(*) filter (where is_listed) as on_the_pages,
  count(*) filter (where tag_names ? 'ro') as in_romanian
from public.writing_prompts where prompt_kind = 'library';
