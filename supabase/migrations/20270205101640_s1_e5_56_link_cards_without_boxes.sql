-- The link preview pictures that show an empty box are drawn again (S1-E5-56; Oscar, 1 Jan 2027).
--
-- Some books hold signs that the picture's fonts lack: an invisible joiner before a dash, a hyphen that
-- doesn't break, a double dash. The drawing library drew an empty box for each of them. The link-cards Edge
-- Function now takes the invisible ones out and writes the others with a sign that reads the same
-- (supabase/functions/link-cards/drawable-signs.ts). A picture is drawn again only when it is asked for, so
-- this migration finds the pictures whose words hold such a sign. All others stay as they are.
--
-- The cards become due in small groups, the way S1-E18-36 did it. A job looks at the next two hundred cards
-- every five minutes, only while no other card is waiting and no classic book was added in the last half
-- hour, so it stops by itself during a book load. The old picture stays until the new one is ready. The job
-- starts half an hour after this migration, because the Edge Function goes out in the same release. After
-- the last card it removes itself. To stop it earlier, unschedule 'mark-link-cards-with-rare-signs'
-- (docs/runbooks/scheduled-jobs.md).


/* ---------- 1. Which cards hold such a sign ---------- */

/**
 * link_card_has_rare_signs: true when the words of a card hold a sign that the picture's fonts lack.
 * The list follows drawable-signs.ts, block by block: accents written as a sign of their own, punctuation
 * and symbols, rare letters and joined letters (ﬁ). supabase/functions/link-cards/rare-signs.test.ts compares
 * the two. Writing that the fonts don't have at all, such as Japanese, is not in the list: those cards have
 * no picture of their own.
 * Input: the card's details (link_card_details()). Returns: true or false. Internal.
 */
create function public.link_card_has_rare_signs(details jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(details::text, '') ~ (
    -- Rare letters, and accents written as a sign of their own.
    '[\u0255\u027c-\u027d\u0285\u0291\u02a5\u02cd\u02d8-\u02d9\u02db\u0302\u0305-\u0307\u030a-\u0322\u0324-\u036f'
    -- Spaces, joiners, dashes, quotation marks and other punctuation.
    || '\u2000-\u2001\u2003-\u2008\u200a\u200c-\u2012\u2015-\u2017\u201b\u201f\u2021\u2023-\u2025\u2027-\u202e'
    || '\u2030-\u2031\u2034-\u2038\u203b-\u2043\u2045-\u209c'
    -- Money, arrows, mathematics, drawings and the long dashes.
    || '\u20b0\u20b6-\u20b7\u20bb\u20c0-\u2112\u2114-\u2115\u2117-\u2121\u2123-\u2190\u2192\u219a-\u2211'
    || '\u2213-\u2214\u2216-\u27ff\u2900-\u2bff\u2e00-\u2e5d'
    -- Joined letters, and the mark that some files start with.
    || '\ufb00-\ufb06\ufeff]');
$$;
revoke execute on function public.link_card_has_rare_signs(jsonb) from public, anon, authenticated;
comment on function public.link_card_has_rare_signs(jsonb) is
  'Internal: true when the words of a link card hold a sign that the picture''s fonts lack (S1-E5-56).';


/* ---------- 2. Marking them, two hundred at a time ---------- */

insert into public.settings (key, value, is_public, description) values
  ('link_card_rare_signs_walk',
   jsonb_build_object('starts_at', now() + interval '30 minutes', 'looked', 0, 'marked', 0, 'is_done', false), false,
   'How far the job has come that draws the link pictures with an empty box again: the last card it looked at, how many it looked at and how many it marked. Written by the job (S1-E5-56).');

/**
 * mark_link_cards_with_rare_signs: looks at the next link cards and makes the ones due whose words hold a
 * sign that the fonts lack.
 *
 * Input: how many cards to look at. Returns: how many it made due; 0 while it waits.
 * What it does next: run_link_card_worker() has the cards drawn; after the last card this job removes
 * itself from the schedule. Internal; pg_cron every 5 minutes.
 */
create function public.mark_link_cards_with_rare_signs(group_size integer default 200)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  walk jsonb := public.setting_value('link_card_rare_signs_walk');
  looked integer;
  marked integer;
  last_card uuid;
begin
  -- Step 1: wait for the first half hour, while other cards are due, and while books are being loaded.
  if now() < (walk ->> 'starts_at')::timestamptz
     or exists (select 1 from public.link_cards where link_cards.stale)
     or exists (select 1 from public.classic_works where classic_works.created_at > now() - interval '30 minutes') then
    return 0;
  end if;
  -- Step 2: the next cards with a picture, in the order of their IDs.
  with next_cards as (
    select link_cards.id, link_cards.subject_kind, link_cards.subject_id
    from public.link_cards
    where link_cards.file_path is not null
      and (walk ->> 'after' is null or link_cards.id > (walk ->> 'after')::uuid)
    order by link_cards.id
    limit greatest(group_size, 1)
  ), marked_cards as (
    -- Step 3: the words haven't changed, so only an empty version makes the worker draw the card again.
    update public.link_cards set stale = true, drawn_version = null
    from next_cards
    cross join lateral public.link_card_details(next_cards.subject_kind, next_cards.subject_id) as details
    where link_cards.id = next_cards.id and public.link_card_has_rare_signs(details)
    returning link_cards.id
  )
  select (select count(*) from next_cards), (select count(*) from marked_cards),
    (select next_cards.id from next_cards order by next_cards.id desc limit 1)
  into looked, marked, last_card;
  -- Step 4: remember the place; nothing left to look at ends the job.
  update public.settings set value = walk || jsonb_build_object(
    'after', coalesce(last_card::text, walk ->> 'after'), 'looked', (walk ->> 'looked')::integer + looked,
    'marked', (walk ->> 'marked')::integer + marked, 'is_done', looked = 0)
  where settings.key = 'link_card_rare_signs_walk';
  if looked = 0 then
    perform cron.unschedule(job.jobname) from cron.job where job.jobname = 'mark-link-cards-with-rare-signs';
  end if;
  return marked;
end;
$$;
revoke execute on function public.mark_link_cards_with_rare_signs(integer) from public, anon, authenticated;
comment on function public.mark_link_cards_with_rare_signs(integer) is
  'Internal: makes the link pictures with an empty box due in small groups, then removes its own job (S1-E5-56); pg_cron every 5 minutes.';

-- Naming the job makes this safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('mark-link-cards-with-rare-signs', '*/5 * * * *',
  'select public.mark_link_cards_with_rare_signs()');
