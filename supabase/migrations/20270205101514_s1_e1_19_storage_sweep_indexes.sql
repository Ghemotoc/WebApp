-- The nightly file cleaning finishes in time (story S1-E1-19; TECHNOLOGY, 23 December 2026).
--
-- storage_files_to_sweep() lists the Storage files that no row points at any more, so that the nightly job
-- can delete them in the time the Privacy notice promises (GDPR art. 5(1)(e) and 17; docs/retention.md). For
-- every file it asks: does a link preview card or a picture still use this name? Without an index the database
-- read the whole table for each file. With 36,000 cards that did not finish in 25 seconds. With these three
-- indexes it takes about one second, also when the query has very little memory.
--
-- The function itself does not change, and it lists the same files as before.
-- To undo it: drop the three indexes.

-- The file a link preview card shows now.
create index if not exists link_cards_file_path_index
  on public.link_cards (file_path);

-- The file the card showed before, kept 30 days more. Most cards never had one, so only those that did are here.
create index if not exists link_cards_previous_file_path_index
  on public.link_cards (previous_file_path) where previous_file_path is not null;

-- The row of a member's picture, found by its place in Storage.
create index if not exists picture_checks_bucket_path_index
  on public.picture_checks (bucket, path);
