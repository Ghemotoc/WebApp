-- Database tests for the indexes of the nightly file cleaning (story S1-E1-19).
-- What it proves:
-- - the three indexes exist;
-- - with 36,000 link preview cards and very little memory, storage_files_to_sweep() finishes;
-- - it lists the same files with and without the indexes, and never a file still in use.
-- Everything is rolled back, the indexes dropped in part 3 included.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

/* ---------- 1. The indexes ---------- */

select has_index('public', 'link_cards', 'link_cards_file_path_index', array['file_path'],
  'the current file of a card has an index');
select has_index('public', 'link_cards', 'link_cards_previous_file_path_index', array['previous_file_path'],
  'the replaced file of a card has an index');
select has_index('public', 'picture_checks', 'picture_checks_bucket_path_index', array['bucket', 'path'],
  'the place of a picture has an index');

/* ---------- Setup: 36,000 cards, each with its file ---------- */

-- Every fourth card replaced a file: 800 of them long ago (due), the others yesterday (kept 30 days).
insert into public.link_cards (subject_kind, subject_id, file_path, alt_text, previous_file_path, replaced_at, stale)
select 'story', gen_random_uuid(), md5('now' || number)::uuid || '.png', 'test 681',
  case when number % 4 = 0 then md5('before' || number)::uuid || '.png' end,
  case when number % 4 = 0 then now() - make_interval(days => case when number <= 3200 then 40 else 1 end) end, false
from generate_series(1, 36000) as number;
insert into storage.objects (bucket_id, name, created_at)
select 'link-cards', file_path, now() - interval '50 days' from public.link_cards where alt_text = 'test 681'
union all
select 'link-cards', previous_file_path, now() - interval '50 days' from public.link_cards
where alt_text = 'test 681' and previous_file_path is not null
union all
-- 50 files that no card ever named.
select 'link-cards', md5('nobody' || number)::uuid || '.png', now() - interval '3 days'
from generate_series(1, 50) as number;
analyze public.link_cards;
analyze storage.objects;

/* ---------- 2. It finishes with very little memory ---------- */

-- About one second on a laptop. The limit is wide, so a slow test machine doesn't fail the build; without the
-- indexes the same call was still running after 25 seconds.
set local work_mem = '64kB';
set local statement_timeout = '15s';
create temp table with_indexes as select bucket_id, name from public.storage_files_to_sweep(1000);
set local statement_timeout = 0;
select pass('the list is ready in time with 36,000 cards and 64 kB of memory');

select is((select count(*)::integer from with_indexes where bucket_id = 'link-cards'), 850,
  'it holds the 800 files replaced more than 30 days ago and the 50 that no card names');
select is_empty($$ select name from with_indexes
    join public.link_cards on link_cards.file_path = with_indexes.name $$,
  'and never the file a card shows now');
select is_empty($$ select name from with_indexes
    join public.link_cards on link_cards.previous_file_path = with_indexes.name
    where link_cards.replaced_at > now() - interval '30 days' $$, 'nor one replaced in the last 30 days');

/* ---------- 3. The same files without the indexes ---------- */

drop index public.link_cards_file_path_index, public.link_cards_previous_file_path_index,
  public.picture_checks_bucket_path_index;
-- Enough memory for the plan that reads each table once, the only one that finishes without them.
set local work_mem = '64MB';
select set_eq('select bucket_id, name from public.storage_files_to_sweep(1000)',
  'select bucket_id, name from with_indexes', 'the list is the same without the indexes');

select * from finish();
rollback;
