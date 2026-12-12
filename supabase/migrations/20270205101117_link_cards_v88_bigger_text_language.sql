-- LINKCARDS-V88: the link preview cards' bigger words, the invite card in the inviter's language,
-- every card drawn again, and a card that fails to draw no longer stays claimed.
--
-- Why (Robert, 12 Dec 2026, 16:31 to 16:37 UTC; canvas Version 88, boards P01 to P06, the kit's
-- "third size step"):
-- - the cards' words are about 1.3 times bigger. The drawing lives in the link-cards Edge
--   Function, but the database decides which cards are drawn again: a card is drawn again only
--   when its fingerprint changes. Until now the fingerprint was the details alone, so a new
--   drawing never reached a card whose details stayed the same. It now carries the drawing's
--   version too (link_card_drawing_version()), and this migration marks every card due;
-- - the site, join and invitation cards go first in the queue: they are the most shared, and the
--   site card had stopped drawing;
-- - an invite link's preview is in the inviter's interface language (invite_link_language()):
--   crawlers send no language of their own, so the link decides; everything else defaults to
--   English;
-- - in production the two site cards were claimed at 16:20:05 UTC and stayed claimed and due.
--   The call that claimed them was a fresh copy of the function (its first call takes two cards)
--   drawing the two heaviest cards (two covers each, with their shadows), and the processor limit
--   stopped it before it could save or log anything. The worker now draws one card in a fresh
--   copy, hands back what it has no time for, and reports a failed card (link_card_worker_save()
--   lets it go and counts the failure); a claim that runs out because its call died is counted
--   too (link_card_worker_claim()). After three failures in a row a card stops being due until
--   its next change or the hourly website check, with a warning in the database log, so one bad
--   card can't hold the head of the queue.
-- Who calls it: the link-cards Edge Function (link_card_worker_claim(), link_card_worker_save())
-- and the invite link's head (server/join-head.ts, invite_link_language()).

/* ---------- 1. Counting failed drawings ---------- */

alter table public.link_cards add column draw_failures integer not null default 0;
alter table public.link_cards add constraint link_cards_draw_failures_counted check (draw_failures >= 0);

comment on column public.link_cards.draw_failures is
  'How many times in a row this card''s drawing failed or its call died; back to 0 once it is drawn or given up (LINKCARDS-V88).';

/* ---------- 2. The fingerprint a card is drawn from ---------- */

/**
 * link_card_drawing_version: the version of the cards' drawing (the link-cards Edge Function).
 * Change it whenever the drawing changes how an existing card looks, and mark the cards due in the
 * same migration, so every card is drawn again. 'v88': canvas Version 88, the third size step.
 * Inputs: none. Returns: the version. Internal.
 */
create or replace function public.link_card_drawing_version()
returns text
language sql
immutable
set search_path = ''
as $$
  select 'v88'::text;
$$;

revoke all on function public.link_card_drawing_version() from public, anon, authenticated;

/**
 * link_card_fingerprint: what a card is drawn from, as one short text: the drawing's version and
 * the card's details. A card is drawn again only when its fingerprint changes.
 * Inputs: the card's details (link_card_details()). Returns: an md5 hash. Internal.
 */
create or replace function public.link_card_fingerprint(details jsonb)
returns text
language sql
immutable
set search_path = ''
as $$
  select md5(public.link_card_drawing_version() || ':' || details::text);
$$;

revoke all on function public.link_card_fingerprint(jsonb) from public, anon, authenticated;

/* ---------- 3. Claiming the due cards ---------- */

/**
 * link_card_worker_claim: the due cards with what each may show, and the files of withdrawn cards.
 * The site, join and invitation cards come first (the most shared), then the others, oldest change
 * first. A card whose earlier claim ran out (its call died before it could report) counts one
 * failure; after three in a row it stops being due until its next change, with a warning in the
 * database log. Inputs: batch_size (1 to 50). Returns: { due: [{ card_id, version, details }],
 * withdrawn: [file names] }. Errors: none. Where it fits: called by the link-cards Edge Function
 * with the service role key, never by visitors.
 */
create or replace function public.link_card_worker_claim(batch_size integer default 25)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  card public.link_cards;
  details jsonb;
  version text;
  due jsonb := '[]'::jsonb;
  withdrawn jsonb := '[]'::jsonb;
begin
  for card in
    select * from public.link_cards
    where link_cards.stale
      and (link_cards.claimed_at is null or link_cards.claimed_at < now() - interval '5 minutes')
    order by (link_cards.subject_kind in ('site', 'join', 'invite')) desc, link_cards.updated_at
    limit least(greatest(coalesce(batch_size, 25), 1), 50)
    for update skip locked
  loop
    -- Step 1: a claim that ran out means the call that drew it died (the processor limit): count
    -- it, and give up on this card for now after three in a row.
    if card.claimed_at is not null then
      if card.draw_failures + 1 >= 3 then
        update public.link_cards set stale = false, claimed_at = null, draw_failures = 0
        where link_cards.id = card.id;
        raise warning 'link card % (%) stopped drawing three times in a row; due again on its next change',
          card.id, card.subject_kind;
        continue;
      end if;
      card.draw_failures := card.draw_failures + 1;
    end if;
    details := public.link_card_details(card.subject_kind, card.subject_id);
    -- Step 2: no card allowed any more: forget the file now (no 30-day grace) and say which.
    if details is null then
      if card.file_path is not null then
        withdrawn := withdrawn || to_jsonb(card.file_path);
      end if;
      update public.link_cards
      set file_path = null, alt_text = null, drawn_version = null, stale = false, claimed_at = null,
          draw_failures = 0,
          previous_file_path = coalesce(card.file_path, card.previous_file_path),
          replaced_at = case when card.file_path is null then card.replaced_at end
      where link_cards.id = card.id;
      continue;
    end if;
    version := public.link_card_fingerprint(details);
    -- Step 3: drawn (or found undrawable) from the same details and drawing already: nothing to do.
    if card.drawn_version = version then
      update public.link_cards set stale = false, claimed_at = null, draw_failures = 0
      where link_cards.id = card.id;
      continue;
    end if;
    -- Step 4: due for drawing.
    update public.link_cards set claimed_at = now(), draw_failures = card.draw_failures
    where link_cards.id = card.id;
    due := due || jsonb_build_object('card_id', card.id, 'version', version, 'details', details);
  end loop;
  return jsonb_build_object('due', due, 'withdrawn', withdrawn);
end;
$$;

comment on function public.link_card_worker_claim(integer) is
  'The link cards due for drawing with what each may show (the site, join and invitation cards first), and the files of withdrawn cards; service role only (NEWLOOK-13b, LINKCARDS-V88).';
revoke all on function public.link_card_worker_claim(integer) from public, anon, authenticated;
grant execute on function public.link_card_worker_claim(integer) to service_role;

/* ---------- 4. Saving what the worker drew ---------- */

/**
 * link_card_worker_release: lets go of one claimed card the worker couldn't draw. A failed card
 * counts one failure and, after three in a row, stops being due until its next change (with a
 * warning in the database log); a card the call had no time for is only let go. Either way it
 * goes to the back of the queue (its updated_at moves). Inputs: the card's ID and true for a
 * failure. Returns: nothing. Internal: link_card_worker_save().
 */
create or replace function public.link_card_worker_release(target_card_id uuid, is_failure boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  card public.link_cards;
begin
  select * into card from public.link_cards where link_cards.id = target_card_id for update;
  -- Only a card that is still claimed; one saved or withdrawn meanwhile stays as it is.
  if not found or card.claimed_at is null then
    return;
  end if;
  if not is_failure then
    update public.link_cards set claimed_at = null where link_cards.id = card.id;
  elsif card.draw_failures + 1 >= 3 then
    update public.link_cards set claimed_at = null, stale = false, draw_failures = 0
    where link_cards.id = card.id;
    raise warning 'link card % (%) failed to draw three times in a row; due again on its next change',
      card.id, card.subject_kind;
  else
    update public.link_cards set claimed_at = null, draw_failures = card.draw_failures + 1
    where link_cards.id = card.id;
  end if;
end;
$$;

revoke all on function public.link_card_worker_release(uuid, boolean) from public, anon, authenticated;

/**
 * link_card_worker_save: points link cards at their newly drawn files, keeping a replaced file 30
 * days, and lets go of the cards the worker couldn't draw ("failed": the drawing or the upload
 * failed; "released": the call had no time left). Inputs: items, a list of { card_id, version,
 * file_path, alt_text }, { card_id, version, undrawable: true }, { card_id, version, failed: true }
 * or { card_id, version, released: true }. Returns: { saved, unused: [file names the database
 * didn't take] }. Errors: invalid_parameter_value for a bad file name or alt text. Where it fits:
 * called by the link-cards Edge Function with the service role key, never by visitors.
 */
create or replace function public.link_card_worker_save(items jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  item jsonb;
  card public.link_cards;
  new_file text;
  new_alt text;
  saved integer := 0;
  unused jsonb := '[]'::jsonb;
begin
  for item in select value from jsonb_array_elements(coalesce(items, '[]'::jsonb)) loop
    -- Step 1: a card the worker couldn't draw is only let go (LINKCARDS-V88).
    if coalesce((item ->> 'failed')::boolean, false) or coalesce((item ->> 'released')::boolean, false) then
      perform public.link_card_worker_release((item ->> 'card_id')::uuid,
                                              coalesce((item ->> 'failed')::boolean, false));
      continue;
    end if;
    -- Step 2: a well-formed file name and alt text (P07: every card has alt text). A card the
    -- worker can't draw (its words use letters the card fonts don't have, such as Arabic or
    -- Chinese) comes back as "undrawable": it keeps no file, so the page shows the colour square.
    if coalesce((item ->> 'undrawable')::boolean, false) then
      new_file := null;
      new_alt := null;
    else
      new_file := item ->> 'file_path';
      new_alt := btrim(coalesce(item ->> 'alt_text', ''));
      if new_file is null or new_file !~ '^[0-9a-f-]{36}\.png$' then
        raise exception 'Unknown file name.' using errcode = 'invalid_parameter_value';
      end if;
      if new_alt = '' or char_length(new_alt) > 300 then
        raise exception 'Alt text is needed, at most 300 characters.' using errcode = 'invalid_parameter_value';
      end if;
    end if;
    -- Step 3: only while the card still shows what the file was drawn from.
    select * into card from public.link_cards where link_cards.id = (item ->> 'card_id')::uuid for update;
    if not found or public.link_card_fingerprint(public.link_card_details(card.subject_kind, card.subject_id))
                    is distinct from item ->> 'version' then
      if new_file is not null then
        unused := unused || to_jsonb(new_file);
      end if;
      -- The details changed while it was drawn: let it go, so the next call draws the new ones.
      if found then
        update public.link_cards set claimed_at = null where link_cards.id = card.id;
      end if;
      continue;
    end if;
    -- Step 4: the new file; the one it replaces is kept 30 days for apps that cached it.
    update public.link_cards
    set file_path = new_file, alt_text = new_alt, drawn_version = item ->> 'version',
        drawn_at = now(), stale = false, claimed_at = null, draw_failures = 0,
        previous_file_path = coalesce(card.file_path, card.previous_file_path),
        replaced_at = case when card.file_path is not null then now() else card.replaced_at end
    where link_cards.id = card.id;
    saved := saved + 1;
  end loop;
  return jsonb_build_object('saved', saved, 'unused', unused);
end;
$$;

comment on function public.link_card_worker_save(jsonb) is
  'Points link cards at their newly drawn files, keeping a replaced file 30 days, and lets go of cards the worker could not draw; service role only (NEWLOOK-13b, LINKCARDS-V88).';
revoke all on function public.link_card_worker_save(jsonb) from public, anon, authenticated;
grant execute on function public.link_card_worker_save(jsonb) to service_role;

/* ---------- 5. The invite link's language ---------- */

/**
 * invite_link_language: the language an invite link's preview is in: the interface language of
 * the person who made the invite (Romanian for a Romanian member's invite, English otherwise),
 * so a crawler that sends no language of its own shows the card the inviter would expect.
 * Inputs: code (as an invite link carries it). Returns: 'ro' or 'en', or null for a code that
 * names no invite. Errors: none. Where it fits: server/join-head.ts for /join/<code>; visitors may
 * call it. It says only a language, never who made the invite (check_invite() already says
 * whether a code exists).
 */
create or replace function public.invite_link_language(code text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select public.link_card_language(profiles.locale)
  from public.invites
  join public.profiles on profiles.id = invites.user_id
  where invites.code_hash = public.invite_code_hash(code)
  limit 1;
$$;

comment on function public.invite_link_language(text) is
  'The language of an invite link''s preview: the inviter''s interface language, ro or en, or null for an unknown code (LINKCARDS-V88).';
revoke all on function public.invite_link_language(text) from public;
grant execute on function public.invite_link_language(text) to anon, authenticated;

/* ---------- 6. Every card drawn again ---------- */

-- The fingerprint carries the drawing's version now, so every card's version changed; marking
-- them due lets the worker draw them all again. Claims are let go (the two site cards were stuck
-- in production) and failures start from nothing. The claim takes the site, join and invitation
-- cards first.
update public.link_cards set stale = true, claimed_at = null, draw_failures = 0;
