-- classics_missing_parts: the parts of a classic collection that aren't in the library yet,
-- listed in their place in the contents, greyed out (boards B21-ClassicMissing and
-- B22-ReaderContents, approved by Robert 3 Dec 2026, 16:36 CET).
--
-- Decision: CLASSICS WHAT READS ON ITS OWN (Robert, 1 Dec 2026, 17:53 and 17:58 CET): a collection
--   we only partly have (a divan with ghazals missing, some episodes of a long poem) loads the parts
--   we have; the missing ones stay in the contents list, greyed out and unselectable, so readers
--   see what is missing.
-- What it adds:
--   1. story_missing_parts: one row per missing part, placed after the published chapter it
--      follows (after_position 0 = before the first chapter), in the work's own order;
--   2. story_missing_parts(story_slug): the rows for one story, for anyone who may open the story.
-- Who writes it: only the classics loader (scripts/classics/load-classic.sql), which runs as the
--   database owner. No member or staff screen writes it.
-- Who reads it: StoryPage (StoryChapterList) and the reader's Contents (ChapterContentsPlace),
--   through story_missing_parts(); staff may read the table itself.
-- Personal data: none. A row is a title from a public-domain work.

/**
 * story_missing_parts: the parts of a classic that aren't in the library yet (B21, B22).
 *
 * Columns: the story; after_position, the position of the chapter the part comes after (0 when it
 *   comes before the first); sequence, its order among the parts after that chapter; its title.
 * Who writes it: the classics loader only. Who reads it: story_missing_parts(), and staff.
 */
create table public.story_missing_parts (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null references public.stories (id) on delete cascade,
  after_position integer not null check (after_position >= 0),
  sequence integer not null check (sequence >= 1),
  title text not null check (char_length(btrim(title)) between 1 and 200),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (story_id, after_position, sequence)
);

comment on table public.story_missing_parts is
  'kind: platform. The parts of a classic collection that are not in the library, greyed out in their place in the contents (B21, B22; Robert, 1 Dec 2026).';

create index story_missing_parts_story_order
  on public.story_missing_parts (story_id, after_position, sequence);

alter table public.story_missing_parts enable row level security;

/**
 * Policy story_missing_parts_select_staff: staff who may view Stories read the rows, to check a
 * classic's contents. Members read them only through story_missing_parts(), which applies the same
 * reader checks as the story page.
 */
create policy story_missing_parts_select_staff
  on public.story_missing_parts
  for select
  to authenticated
  using (public.staff_may('stories', 'view'));

comment on policy story_missing_parts_select_staff on public.story_missing_parts is
  'Staff with Stories view read missing parts; members go through story_missing_parts() (B21).';

grant select on public.story_missing_parts to authenticated;  -- story_missing_parts_select_staff

-- updated_at follows every change, like the other tables.
create trigger story_missing_parts_set_updated_at
  before update on public.story_missing_parts
  for each row execute function public.set_updated_at();

/**
 * story_missing_parts(story_slug): the missing parts of one story, in the work's order.
 *
 * Inputs: the story's address. Returns: a JSON array of {after_position, title}, ordered; empty
 *   when the story has none, or when the caller may not open the story (the same checks as the
 *   story page: readable chapter, rating, moderation, blocks, reader_visible_story_anywhere()).
 * Errors: none. Where it fits: src/features/reading/api/missingParts.ts, for the story page's
 *   chapter list and the reader's Contents (B21, B22).
 */
create function public.story_missing_parts(story_slug text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  -- Step 1: the story only when this caller may open it; then its missing parts in order.
  select coalesce(jsonb_agg(
           jsonb_build_object('after_position', parts.after_position, 'title', parts.title)
           order by parts.after_position, parts.sequence), '[]'::jsonb)
  from public.reader_visible_story_anywhere(story_slug) as story
  join public.story_missing_parts as parts on parts.story_id = story.id;
$$;

comment on function public.story_missing_parts(text) is
  'The parts of a classic not in the library, in order, for anyone who may open the story (B21, B22).';

revoke all on function public.story_missing_parts(text) from public;
grant execute on function public.story_missing_parts(text) to anon, authenticated;
