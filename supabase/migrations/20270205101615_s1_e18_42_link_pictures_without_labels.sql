-- s1_e18_42_link_pictures_without_labels: the pictures that lose their small label are drawn again, once.
--
-- Story: S1-E18-42 (Sasha, 28 Dec 2026, after Robert's rule of 14 Dec 2026: no small label above a heading).
--   Goes with the drawing code in supabase/functions/link-cards/.
-- What it does: makes the pictures of help pages, guides, landing pages, invitations, private spaces,
--   classes, public spaces and writers due again. Stories, chapters and threads keep theirs: the line above
--   their title names the genre, the chapter or the space, which stands nowhere else.
-- With S1-E18-41: this job covers everything that job would draw, so it takes its place. When both go live
--   together, each picture is drawn once.
-- Personal data: none. Undo: remove the job; the old pictures stay until the new ones are ready.

-- Step 1: the job and the function of S1-E18-41 have no more work to do.
select cron.unschedule(job.jobname) from cron.job where job.jobname = 'redraw-website-link-pictures';
drop function public.redraw_website_link_pictures(timestamptz);

/**
 * redraw_link_pictures_once: makes the pictures of some kinds due again, once. The empty version makes the
 * worker draw a picture even when its words are the same. The old picture stays until the new one is ready.
 *
 * Inputs: the kinds (link_cards.subject_kind), and the moment to wait for, so that the new drawing code is
 *   in place.
 * Returns: how many pictures are due; 0 while it waits. Errors: none.
 * Internal: pg_cron, every five minutes; it removes its own job after the one time it works.
 */
create function public.redraw_link_pictures_once(kinds text[], not_before timestamptz) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  due integer;
begin
  -- Step 1: too early.
  if now() < not_before then
    return 0;
  end if;
  -- Step 2: every picture of these kinds.
  update public.link_cards set stale = true, drawn_version = null where link_cards.subject_kind = any(kinds);
  get diagnostics due = row_count;
  -- Step 3: once is enough.
  perform cron.unschedule(job.jobname) from cron.job where job.jobname = 'redraw-link-pictures-once';
  return due;
end;
$$;

revoke execute on function public.redraw_link_pictures_once(text[], timestamptz) from public, anon, authenticated;
comment on function public.redraw_link_pictures_once(text[], timestamptz) is
  'Internal: draws the link pictures of some kinds again, once, after a change of the drawing, then removes its own job (S1-E18-42); pg_cron.';

-- Step 2: half an hour leaves the link-cards Edge Function time to be deployed.
select cron.schedule('redraw-link-pictures-once', '*/5 * * * *',
  format('select public.redraw_link_pictures_once(%L, %L)',
    array['site', 'landing', 'help', 'guide', 'invite', 'private_space', 'class', 'space', 'writer'],
    now() + interval '30 minutes'));
