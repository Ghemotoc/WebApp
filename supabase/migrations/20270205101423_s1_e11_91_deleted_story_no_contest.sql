-- A story its writer deleted can't win a contest (S1-E11-91; Laura, LEGAL, 23 Dec 2026).
--
-- Deleting a story hides it at once and keeps it for 30 days, so the writer can undo it. Its contest entry
-- stayed "valid" all that time: staff could still place it, publish it as the winner and send its writer a
-- certificate. The entry now counts only while its story is there. Nothing is written on the entry, so
-- undoing the deletion makes it count again, with the placing it had, and an entry that staff disqualified
-- stays disqualified.
--
-- Three functions refuse or leave out such an entry (placing, publishing, the prize), one skips it
-- (certificates), three stop counting or naming it (the results on the contest's page, the list of results,
-- the Writers' hub) and the staff list calls it "Story deleted". A certificate issued before the story was
-- deleted stays valid.


/* ---------- 1. When an entry counts ---------- */

/**
 * contest_entry_counts: true while an entry is valid and its story is there.
 * Input: the entry. Internal: called by every function below.
 */
create function public.contest_entry_counts(entry public.contest_entries)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select entry.status = 'valid' and exists (
    select 1 from public.stories where stories.id = entry.story_id and stories.deleted_at is null);
$$;
revoke execute on function public.contest_entry_counts(public.contest_entries) from public, anon, authenticated;
comment on function public.contest_entry_counts(public.contest_entries) is
  'Internal: true while a contest entry is valid and its story is not deleted (S1-E11-91).';


/* ---------- 2. What staff do ---------- */

/**
 * admin_contest_entries: as in S1-E11-15; a valid entry whose story is deleted has the status
 * 'story_deleted', so the page offers no placing, prize or disqualifying (S1-E11-91).
 * Errors: insufficient_privilege for anyone but the owner and admins.
 */
create or replace function public.admin_contest_entries(target_contest_id uuid) returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
begin
  -- Step 1: only the owner and admins run contests.
  perform public.require_contest_staff();
  -- Step 2: the entries, with only what judging needs to know about the writer.
  return (
    select coalesce(jsonb_agg(jsonb_build_object(
        'id', entries.id,
        'pen_name', public.display_name(profiles.handle, profiles.pen_name),
        'age_group', public.age_band_of(entries.user_id),
        'story_title', stories.title,
        'story_slug', stories.slug,
        'rating', stories.rating,
        -- GAPS-14: a story labelled fan fiction after it was entered, for staff to judge.
        'is_fan_fiction', stories.is_fan_fiction,
        'words', (select coalesce(sum(chapters.published_word_count), 0) from public.chapters
                  where chapters.story_id = stories.id and chapters.status = 'published'
                    and chapters.deleted_at is null),
        'entered_at', entries.entered_at,
        -- S1-E11-91: the writer deleted the story; the entry counts again if they undo that.
        'status', case when entries.status = 'valid' and stories.deleted_at is not null then 'story_deleted'
                       else entries.status end,
        'statement_reference', statements.reference,
        'placing', entries.award,
        'prize_sent_at', entries.prize_sent_at,
        'needs_parent_consent', public.age_band_of(entries.user_id) not in ('16_to_17', '18_plus')
      ) order by entries.entered_at desc), '[]'::jsonb)
    from public.contest_entries as entries
    join public.profiles on profiles.id = entries.user_id
    join public.stories on stories.id = entries.story_id
    left join public.statements_of_reasons as statements on statements.id = entries.statement_id
    where entries.contest_id = target_contest_id
  );
end;
$$;

/**
 * admin_set_contest_placing: as in S1-E11-15, plus the hint 'story_deleted' (check_violation) for an entry
 * whose story the writer deleted (S1-E11-91).
 */
create or replace function public.admin_set_contest_placing(target_entry_id uuid, wanted_placing text) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  entry public.contest_entries;
  target public.contests;
begin
  -- Step 1: owner or admin, a known placing and a valid entry.
  perform public.require_contest_staff();
  if wanted_placing is not null and wanted_placing not in ('winner', 'finalist') then
    raise exception 'A placing is winner, finalist or none.' using errcode = 'check_violation', hint = 'bad_placing';
  end if;
  select * into entry from public.contest_entries where id = target_entry_id for update;
  if entry.id is null then
    raise exception 'There is no such entry.' using errcode = 'no_data_found', hint = 'no_entry';
  end if;
  if entry.status <> 'valid' then
    raise exception 'Only a valid entry can place.' using errcode = 'check_violation', hint = 'not_valid';
  end if;
  if not public.contest_entry_counts(entry) then
    raise exception 'The writer deleted this story.' using errcode = 'check_violation', hint = 'story_deleted';
  end if;
  -- Step 2: judging starts once entries close, so nobody is placed while others can still enter.
  select * into target from public.contests where id = entry.contest_id;
  if not public.contest_entries_have_closed(target) then
    raise exception 'Choose results once entries close.' using errcode = 'check_violation', hint = 'entries_open';
  end if;
  -- Step 3: the placing, then the audit row.
  update public.contest_entries set award = wanted_placing where id = entry.id;
  perform public.log_staff_action('contest.placing_set', 'contests', entry.id::text, entry.user_id, null,
    jsonb_build_object('placing', entry.award), jsonb_build_object('placing', wanted_placing, 'contest_id', target.id));
end;
$$;

/**
 * admin_publish_contest_results: as in S1-E11-15; the winner it needs is one whose story is still there
 * (S1-E11-91).
 */
create or replace function public.admin_publish_contest_results(target_contest_id uuid) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  target public.contests;
begin
  -- Step 1: owner or admin, a closed contest, not published yet.
  perform public.require_contest_staff();
  select * into target from public.contests where id = target_contest_id for update;
  if target.id is null then
    raise exception 'There is no such contest.' using errcode = 'no_data_found', hint = 'no_contest';
  end if;
  if not public.contest_entries_have_closed(target) then
    raise exception 'Publish results once entries close.' using errcode = 'check_violation', hint = 'entries_open';
  end if;
  if target.results_published_at is not null then
    raise exception 'The results are already published.' using errcode = 'check_violation', hint = 'already_published';
  end if;
  -- Step 2: at least one winner, or there is nothing to announce.
  if not exists (select 1 from public.contest_entries as entries
                 where entries.contest_id = target.id and public.contest_entry_counts(entries) and entries.award = 'winner') then
    raise exception 'Choose at least one winner first.' using errcode = 'check_violation', hint = 'no_winner';
  end if;
  -- Step 3: publish, then the audit row.
  update public.contests set results_published_at = now() where id = target.id;
  perform public.log_staff_action('contest.results_published', 'contests', target.id::text, null, null,
    null, jsonb_build_object('results_published', true));
end;
$$;

/**
 * admin_mark_contest_prize_sent: as in S1-E11-15, plus the hint 'story_deleted' (check_violation) for a
 * winner whose story is deleted (S1-E11-91).
 */
create or replace function public.admin_mark_contest_prize_sent(target_entry_id uuid, parent_consent_on_file boolean) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  entry public.contest_entries;
  needs_parent boolean;
begin
  -- Step 1: owner or admin, a valid winner of a contest whose results are out, not sent yet.
  perform public.require_contest_staff();
  select * into entry from public.contest_entries where id = target_entry_id for update;
  if entry.id is null then
    raise exception 'There is no such entry.' using errcode = 'no_data_found', hint = 'no_entry';
  end if;
  if entry.status <> 'valid' or entry.award is distinct from 'winner' then
    raise exception 'Only a winner gets a prize.' using errcode = 'check_violation', hint = 'not_a_winner';
  end if;
  if not public.contest_entry_counts(entry) then
    raise exception 'The writer deleted this story.' using errcode = 'check_violation', hint = 'story_deleted';
  end if;
  if not exists (select 1 from public.contests where contests.id = entry.contest_id and contests.results_published_at is not null) then
    raise exception 'Publish the results first.' using errcode = 'check_violation', hint = 'not_published';
  end if;
  if entry.prize_sent_at is not null then
    raise exception 'This prize is already marked as sent.' using errcode = 'check_violation', hint = 'already_sent';
  end if;
  -- Step 2: under 16, or not known, needs the parent's or guardian's consent on file (criterion 10).
  needs_parent := public.age_band_of(entry.user_id) not in ('16_to_17', '18_plus');
  if needs_parent and not coalesce(parent_consent_on_file, false) then
    raise exception 'Confirm the parent''s or guardian''s consent first.' using errcode = 'check_violation', hint = 'parent_consent_needed';
  end if;
  -- Step 3: the date and the confirmation, then the audit row.
  update public.contest_entries
  set prize_sent_at = now(), prize_parent_consent = needs_parent and coalesce(parent_consent_on_file, false)
  where id = entry.id;
  perform public.log_staff_action('contest.prize_sent', 'contests', entry.id::text, entry.user_id, null,
    null, jsonb_build_object('parent_consent_on_file', needs_parent and coalesce(parent_consent_on_file, false)));
end;
$$;

/**
 * admin_issue_contest_certificates: as in S1-E11-15; an entry whose story is deleted gets none until the
 * writer undoes that and staff issue again (S1-E11-91).
 */
create or replace function public.admin_issue_contest_certificates(target_contest_id uuid) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  contest public.contests;
  entry public.contest_entries;
  issued_count integer := 0;
begin
  -- Step 1: only the owner and admins, and only after the results are published.
  perform public.require_contest_staff();
  select * into contest from public.contests where contests.id = target_contest_id for update;
  if contest.id is null then
    raise exception 'There is no such contest.' using errcode = 'no_data_found', hint = 'no_contest';
  end if;
  if contest.results_published_at is null then
    raise exception 'Publish the results first.' using errcode = 'check_violation', hint = 'not_published';
  end if;
  -- Step 2: one certificate per valid entry; withdrawn and disqualified entries, and deleted
  -- stories, get none.
  for entry in
    select * from public.contest_entries
    where contest_entries.contest_id = contest.id and public.contest_entry_counts(contest_entries)
  loop
    if public.write_contest_certificate(contest, entry) is not null then
      issued_count := issued_count + 1;
      perform public.notify(entry.user_id, 'certificate_issued', null,
        jsonb_build_object('landing_page_id', contest.landing_page_id));
    end if;
  end loop;
  -- Step 3: the audit row.
  perform public.log_staff_action('contest.certificates_issued', 'contests', contest.id::text, null,
    null, null, jsonb_build_object('count', issued_count));
  return jsonb_build_object('issued', issued_count);
end;
$$;


/* ---------- 3. What everyone reads ---------- */

/**
 * contest_results_json: as in S1-E11-15, without a placed entry whose story is deleted (S1-E11-91).
 */
create or replace function public.contest_results_json(target_page_id uuid, content jsonb) returns jsonb
language sql stable security definer
set search_path = ''
as $$
  select case when contests.results_published_at is null then null else coalesce((
    select jsonb_agg(jsonb_build_object(
        'placing', entries.award,
        'pen_name', public.display_name(profiles.handle, profiles.pen_name),
        'story', (select jsonb_build_object('slug', listed.slug, 'title', listed.title)
                  from public.listed_stories('updated', null, null, null, null) as listed
                  where listed.id = entries.story_id
                    and listed.rating = any (public.landing_youngest_ratings(content)))
      ) order by entries.award desc, profiles.handle)
    from public.contest_entries as entries
    join public.profiles on profiles.id = entries.user_id
    where entries.contest_id = contests.id and public.contest_entry_counts(entries) and entries.award is not null
  ), '[]'::jsonb) end
  from public.contests
  where contests.landing_page_id = target_page_id;
$$;

/**
 * contests_with_results: as before, counting and naming only entries whose story is there (S1-E11-91).
 */
create or replace function public.contests_with_results() returns table(contest_id uuid, name_ro text, name_en text, page_slug text, results_published_at timestamp with time zone, entry_count integer, winner_name text, sponsor_name text)
language sql stable security definer
set search_path = ''
as $$
  select contests.id, contests.name_ro, contests.name_en, pages.slug,
    contests.results_published_at,
    -- Step 1: the entries that counted (withdrawn and disqualified ones and deleted stories don't).
    (select count(*)::integer from public.contest_entries
     where contest_entries.contest_id = contests.id and public.contest_entry_counts(contest_entries)),
    -- Step 2: the winner by pen name, as the landing page names them; the first by handle when
    -- staff named more than one.
    coalesce((select public.display_name(profiles.handle, profiles.pen_name)
              from public.contest_entries as entries
              join public.profiles on profiles.id = entries.user_id
              where entries.contest_id = contests.id and public.contest_entry_counts(entries)
                and entries.award = 'winner'
              order by profiles.handle
              limit 1), ''),
    contests.sponsor_name
  from public.contests
  join public.landing_pages as pages on pages.id = contests.landing_page_id
  -- Step 3: only published results on a page that still shows. The live version is joined and
  -- its id tested, because a whole row "is not null" only when every one of its columns is.
  cross join lateral public.landing_page_live_version(pages.id) as live
  where contests.results_published_at is not null
    and pages.archived_at is null
    and live.id is not null
  order by contests.results_published_at desc, contests.name_en
  limit 50;
$$;

/**
 * writers_hub_contests: as before, counting only entries whose story is there (S1-E11-91).
 */
create or replace function public.writers_hub_contests() returns table(contest_id uuid, name_ro text, name_en text, page_slug text, entries_close_on date, word_limit integer, prize_ro text, prize_en text, entry_count integer, cover jsonb, cover_alt_ro text, cover_alt_en text, sponsor_name text, audience public.story_rating)
language sql stable security definer
set search_path = ''
as $$
  select contests.id, contests.name_ro, contests.name_en, pages.slug,
    contests.entries_close_on, contests.word_limit, contests.prize_ro, contests.prize_en,
    -- Entries that count today: not withdrawn, not disqualified, the story not deleted.
    (select count(*)::integer from public.contest_entries
     where contest_entries.contest_id = contests.id and public.contest_entry_counts(contest_entries)),
    -- The picture as this caller may see it; {} when the page has none.
    coalesce((select jsonb_build_object(picture_checks.id, public.picture_state_json(picture_checks))
              from public.picture_checks
              where picture_checks.id::text = cover_block.block ->> 'picture_id'
                and picture_checks.kind = 'landing_picture' and picture_checks.deleted_at is null),
             '{}'::jsonb),
    coalesce(cover_block.block -> 'ro' ->> 'alt', ''),
    coalesce(cover_block.block -> 'en' ->> 'alt', ''),
    contests.sponsor_name,
    -- The audience: the youngest age group the contest takes, as the rating those writers may
    -- read (13 to 15 → 13+, 16 to 17 → 16+, adults only → 18+), so the hub writes the same words
    -- as a story's rating.
    case
      when '13_to_15' = any (contests.age_groups) then '13_plus'::public.story_rating
      when '16_to_17' = any (contests.age_groups) then '16_plus'::public.story_rating
      else '18_plus'::public.story_rating
    end
  from public.contests
  join public.landing_pages as pages on pages.id = contests.landing_page_id
  -- The live version's first block that carries a picture, top to bottom (the hero comes first).
  left join lateral (
    select each_block.block
    from public.landing_page_live_version(pages.id) as live
    cross join lateral jsonb_array_elements(coalesce(live.content -> 'blocks', '[]'::jsonb))
      with ordinality as each_block(block, place)
    where each_block.block ->> 'picture_id' is not null
    order by each_block.place
    limit 1
  ) as cover_block on true
  -- Step 1: only signed-in writers; a visitor sees the contest on its landing page instead.
  where (select auth.uid()) is not null
    -- Step 2: the contest takes entries today and its landing page still shows.
    and public.contest_takes_entries_today(contests)
    and pages.archived_at is null
    -- Step 3: the writer's age group and market are among the contest's (criterion 1).
    and public.contest_writer_fits(contests)
  order by contests.entries_close_on, contests.name_en;
$$;
