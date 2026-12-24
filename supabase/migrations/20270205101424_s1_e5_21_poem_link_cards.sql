-- The link preview pictures of classic poems are drawn again (S1-E5-21; Robert, 23 Dec 2026: a poem looks
-- like a poem everywhere).
--
-- A classic's picture quotes its opening line. For a poem, or a play in verse, the old drawing ran the
-- first lines together; since S1-E5-20 the drawing keeps the first line alone. A picture is drawn again only
-- when its fingerprint changes, and the words a poem's picture is drawn from haven't changed. So the
-- fingerprint of a card that quotes verse now carries a mark. Prose cards and cards without a quote keep
-- the fingerprint they have, so none of those is drawn again.
--
-- The cards become due in small groups. A job looks at the next hundred classic cards every five minutes,
-- only while no other card is waiting and no classic book was added in the last half hour, so it stops by
-- itself during a book load. The old picture stays until the new one is ready (link_card_worker_save()).
-- After the last card the job removes itself. To stop it earlier, unschedule 'mark-poem-link-cards'
-- (docs/runbooks/scheduled-jobs.md).
--
-- The drawing of S1-E5-20 (the link-cards Edge Function) must be live before this migration.


/* ---------- 1. Which cards quote verse ---------- */

/**
 * link_card_quotes_verse: true when a card quotes the opening of a text whose writer set the line breaks.
 * Markdown stores such a break as two spaces or a backslash at the end of the line, the same rule as
 * SET_LINE_BREAK in supabase/functions/link-cards/opening-line.ts.
 * Input: the card's details (link_card_details()). Returns: true or false. Internal.
 */
create function public.link_card_quotes_verse(details jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(details ->> 'opening', '') ~ '( {2,}|\\)\n';
$$;
revoke execute on function public.link_card_quotes_verse(jsonb) from public, anon, authenticated;
comment on function public.link_card_quotes_verse(jsonb) is
  'Internal: true when a link card quotes a poem or a play in verse (S1-E5-21).';

/**
 * link_card_fingerprint: what a card is drawn from, as one short text: the drawing's version, the mark of
 * a card that quotes verse (S1-E5-21) and the card's details. A card is drawn again only when its
 * fingerprint changes.
 * Input: the card's details (link_card_details()). Returns: an md5 hash. Internal.
 */
create or replace function public.link_card_fingerprint(details jsonb)
returns text
language sql
immutable
set search_path = ''
as $$
  select md5(public.link_card_drawing_version()
    || case when public.link_card_quotes_verse(details) then ':verse' else '' end
    || ':' || details::text);
$$;


/* ---------- 2. Marking them, a hundred at a time ---------- */

insert into public.settings (key, value, is_public, description) values
  ('poem_link_cards_walk', '{"looked": 0, "marked": 0, "is_done": false}', false,
   'How far the job that marks the link pictures of classic poems has come: the last card it looked at, how many it looked at and how many it marked. Written by the job (S1-E5-21).');

/**
 * mark_poem_link_cards: looks at the next classic cards and marks the ones that quote verse as due.
 *
 * Input: how many cards to look at. Returns: how many it marked; 0 while other cards wait or books load.
 * What it does next: run_link_card_worker() has the marked cards drawn; after the last card this job
 * removes itself from the schedule. Internal; pg_cron every 5 minutes.
 */
create function public.mark_poem_link_cards(group_size integer default 100)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  walk jsonb := public.setting_value('poem_link_cards_walk');
  looked integer;
  marked integer;
  last_card uuid;
begin
  -- Step 1: wait while other cards are due, or while books are being loaded.
  if exists (select 1 from public.link_cards where link_cards.stale)
     or exists (select 1 from public.classic_works where classic_works.created_at > now() - interval '30 minutes') then
    return 0;
  end if;
  -- Step 2: the next cards of classic works, in the order of their IDs.
  with next_cards as (
    select link_cards.id, link_cards.subject_id
    from public.link_cards
    join public.stories on stories.id = link_cards.subject_id and stories.classic_author_id is not null
    where link_cards.subject_kind = 'story'
      and (walk ->> 'after' is null or link_cards.id > (walk ->> 'after')::uuid)
    order by link_cards.id
    limit greatest(group_size, 1)
  ), marked_cards as (
    -- Step 3: only a card whose fingerprint would change, so one drawn since then is left alone.
    update public.link_cards set stale = true
    from next_cards
    cross join lateral public.link_card_story_details(next_cards.subject_id) as details
    where link_cards.id = next_cards.id and public.link_card_quotes_verse(details)
      and link_cards.drawn_version is distinct from public.link_card_fingerprint(details)
    returning link_cards.id
  )
  select (select count(*) from next_cards), (select count(*) from marked_cards),
    (select next_cards.id from next_cards order by next_cards.id desc limit 1)
  into looked, marked, last_card;
  -- Step 4: remember the place; nothing left to look at ends the job.
  update public.settings set value = jsonb_build_object('after', coalesce(last_card::text, walk ->> 'after'),
    'looked', (walk ->> 'looked')::integer + looked, 'marked', (walk ->> 'marked')::integer + marked,
    'is_done', looked = 0)
  where settings.key = 'poem_link_cards_walk';
  if looked = 0 then
    perform cron.unschedule(job.jobname) from cron.job where job.jobname = 'mark-poem-link-cards';
  end if;
  return marked;
end;
$$;
revoke execute on function public.mark_poem_link_cards(integer) from public, anon, authenticated;
comment on function public.mark_poem_link_cards(integer) is
  'Internal: marks the link cards of classic poems due in small groups, then removes its own job (S1-E5-21); pg_cron every 5 minutes.';

-- Naming the job makes this safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('mark-poem-link-cards', '*/5 * * * *', 'select public.mark_poem_link_cards()');
