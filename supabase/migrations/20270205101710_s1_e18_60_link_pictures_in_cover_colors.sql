-- The link preview pictures of stories, chapters and threads are drawn again in their new look (S1-E18-60;
-- Robert, 1 Jan 2027).
--
-- A picture takes the color of its story's cover now, and a quiet line under the writer's name replaces the
-- small label above the title (supabase/functions/link-cards/card-look.ts). A picture is drawn again only
-- when it is asked for, so this migration asks for every picture of these three kinds that is there. The
-- other kinds keep their look.
--
-- The cards become due in small groups, the way S1-E5-56 did it. A job takes the next two hundred cards
-- every five minutes, only while no other card is waiting and no classic book was added in the last half
-- hour, so it stops by itself during a book load. The old picture stays until the new one is ready. The job
-- starts half an hour after this migration, because the Edge Function goes out in the same release. After
-- the last card it removes itself. To stop it earlier, unschedule 'redraw-link-cards-in-cover-colors'
-- (docs/runbooks/scheduled-jobs.md).

insert into public.settings (key, value, is_public, description) values
  ('link_card_cover_colors_walk',
   jsonb_build_object('starts_at', now() + interval '30 minutes', 'marked', 0, 'is_done', false), false,
   'How far the job has come that draws the link pictures of stories, chapters and threads again in the colors of their cover: the last card it took and how many it asked for. Written by the job (S1-E18-60).');

/**
 * redraw_link_cards_in_cover_colors: makes the next link cards of stories, chapters and threads due, so
 * they are drawn in the new look.
 *
 * Input: how many cards to take. Returns: how many it made due; 0 while it waits and at the end.
 * What it does next: run_link_card_worker() has the cards drawn; after the last card this job removes
 * itself from the schedule. Internal; pg_cron every 5 minutes.
 */
create function public.redraw_link_cards_in_cover_colors(group_size integer default 200)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  walk jsonb := public.setting_value('link_card_cover_colors_walk');
  marked integer;
  last_card uuid;
begin
  -- Step 1: wait for the first half hour, while other cards are due, and while books are being loaded.
  if now() < (walk ->> 'starts_at')::timestamptz
     or exists (select 1 from public.link_cards where link_cards.stale)
     or exists (select 1 from public.classic_works where classic_works.created_at > now() - interval '30 minutes') then
    return 0;
  end if;
  -- Step 2: the next cards with a picture, in the order of their IDs. One that was drawn after the job
  -- began has the new look already.
  with next_cards as (
    select link_cards.id
    from public.link_cards
    where link_cards.subject_kind in ('story', 'chapter', 'thread')
      and link_cards.file_path is not null
      and (link_cards.drawn_at is null or link_cards.drawn_at < (walk ->> 'starts_at')::timestamptz)
      and (walk ->> 'after' is null or link_cards.id > (walk ->> 'after')::uuid)
    order by link_cards.id
    limit greatest(group_size, 1)
  ), marked_cards as (
    -- Step 3: the words haven't changed, so only an empty version makes the worker draw the card again.
    update public.link_cards set stale = true, drawn_version = null
    from next_cards
    where link_cards.id = next_cards.id
    returning link_cards.id
  )
  select (select count(*) from marked_cards),
    (select next_cards.id from next_cards order by next_cards.id desc limit 1)
  into marked, last_card;
  -- Step 4: remember the place; nothing left to take ends the job.
  update public.settings set value = walk || jsonb_build_object(
    'after', coalesce(last_card::text, walk ->> 'after'),
    'marked', (walk ->> 'marked')::integer + marked, 'is_done', marked = 0)
  where settings.key = 'link_card_cover_colors_walk';
  if marked = 0 then
    perform cron.unschedule(job.jobname) from cron.job where job.jobname = 'redraw-link-cards-in-cover-colors';
  end if;
  return marked;
end;
$$;
revoke execute on function public.redraw_link_cards_in_cover_colors(integer) from public, anon, authenticated;
comment on function public.redraw_link_cards_in_cover_colors(integer) is
  'Internal: has the link pictures of stories, chapters and threads drawn again in the colors of their cover, in small groups, then removes its own job (S1-E18-60); pg_cron every 5 minutes.';

-- Naming the job makes this safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('redraw-link-cards-in-cover-colors', '*/5 * * * *',
  'select public.redraw_link_cards_in_cover_colors()');
