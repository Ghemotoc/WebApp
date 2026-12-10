-- NEWLOOK-7b (board D20, the chapter's History): a new reason for a chapter revision, "autosave",
-- for the snapshots the editor keeps while the writer types (at most one every 10 minutes).
--
-- Its own migration because Postgres can't use an enum value in the same transaction that adds
-- it; 20270205100951_newlook_7b_chapter_history.sql uses it.
-- Who reads it: my_chapter_versions(), restore_chapter_version() and
-- purge_old_chapter_autosaves(), all in the next migration.

alter type public.revision_reason add value if not exists 'autosave';

comment on type public.revision_reason is
  'Why a chapter revision was written: published, edited, restored (S1-E3-03, S1-E11-08) or autosave, a snapshot the editor keeps at most every 10 minutes for History (NEWLOOK-7b, board D20).';
