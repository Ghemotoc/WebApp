/**
 * ADULT-18 part D (S1-E10-16): which signed-in members may read Adult (18+) work.
 *
 * Why: Robert, decision card, 22 Dec 2026, 23:47 UTC: a date of birth is enough for a signed-in
 * adult. The age check stays only where a country's law asks for it. Before, the "18 or over" result
 * of the age check was needed in every country, so an adult with only a date of birth was refused.
 *
 * What it does:
 * - rating_allows('18_plus') asks for the full date of birth, 18 or over. In the countries of
 *   age_check_countries (GB, AU and BR) it asks for the "18 or over" result too;
 * - adult_check_needed_here() counts the country of the account as well as the connection's, so an
 *   account from one of those countries needs the check wherever it reads from;
 * - the link pictures of Adult classics are drawn once more: since S1-E10-15 they quote no text, but
 *   pictures drawn before that still did (SAFETY, 23 Dec 2026).
 * What stays: a member whose check says only "13 or over", or failed, stays out whatever the date
 *   says, and so does an account with only a year of birth, until it gives the date. The same rule
 *   decides who sees and picks the Erotica genre. The three younger ratings are unchanged.
 *
 * Who calls it: every way a reader reaches a story, and the policy genres_select_public.
 * Undo: put back the two functions from schema.sql of the release before. No member's data changes.
 */

/* ---------- 1. Where the law asks for an age check ---------- */

/**
 * adult_check_needed_here: whether the caller needs the age check before Adult (18+) work, because
 *   the connection or the account is in one of the age_check_countries.
 * Returns: true or false; false when neither country is known.
 * Internal: rating_allows(), visitor_adult_gate() and mature_check_needed_here().
 */
create or replace function public.adult_check_needed_here()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(public.setting_value('age_check_countries'), '[]'::jsonb)
    ?| array[
      -- The country of the connection (the member's own when the site sent none).
      upper(coalesce(public.viewer_country(), '')),
      -- The country of the account; a visitor has none.
      upper(coalesce((select profiles.country_code from public.profiles
                      where profiles.id = (select auth.uid())), ''))];
$$;
comment on function public.adult_check_needed_here() is
  'Internal: true when the connection or the account is in the age_check_countries (GB, AU, BR); false when neither is known (S1-E10-15, S1-E10-16).';

/* ---------- 2. Who may see a rating ---------- */

/**
 * rating_allows: may the caller see a story with this rating? The one rule every reader path uses.
 * Input: story_rating, the story's rating.
 * Returns: true or false. A visitor gets All ages and 13+ here; what a visitor may open beyond the
 *   lists is decided by visitor_may_open_rating() and visitor_adult_gate().
 */
create or replace function public.rating_allows(story_rating public.story_rating)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  band public.age_band := public.age_band();
  member record;
begin
  -- Step 1: the two ratings every signed-in person and every visitor may see.
  if story_rating = 'all_ages' then
    return true;
  end if;
  if story_rating = '13_plus' then
    return band in ('13_to_15', '16_to_17', '18_plus', 'unknown');
  end if;
  -- Step 2: 16+ needs 16 and over (a visitor's band is 'unknown': no).
  if story_rating = '16_plus' then
    return band in ('16_to_17', '18_plus');
  end if;
  -- Step 3: 18+ needs 18 and over. While only invited adults join (adults_only), that is enough.
  if band <> '18_plus' then
    return false;
  end if;
  if public.is_feature_enabled('adults_only') then
    return true;
  end if;
  -- A staff account has no date of birth. It reads everything on the site and counts as 18 and over
  -- (Robert, 1 Dec 2026).
  if public.is_staff_account((select auth.uid())) then
    return true;
  end if;
  -- Step 4: a check that says less than 18, or that failed, wins over the date of birth, and an
  -- account with only a year gives its date first (Robert, 22 Dec 2026, 23:47 UTC; S1-E10-16).
  select profiles.birth_date, profiles.age_check_result into member
  from public.profiles where profiles.id = (select auth.uid());
  if member.birth_date is null or member.age_check_result in ('13_or_over', 'failed') then
    return false;
  end if;
  -- Step 5: the date is enough, except where the law asks for the age check.
  return member.age_check_result = '18_or_over' or not public.adult_check_needed_here();
end;
$$;
comment on function public.rating_allows(public.story_rating) is
  'May the caller see a story with this rating; the one rule every reader path uses. 18+ needs a date of birth of 18 or over, and the age check in the age_check_countries (S1-E3-06, S1-E10-16, rule 18).';

/* ---------- 3. Link pictures drawn before S1-E10-15 ---------- */

-- Classics that are Adult, or that hold a chapter that is Adult by itself: the drawing worker takes
-- each stale picture in turn and draws it from link_card_story_details(), which sends no text.
update public.link_cards
set stale = true, claimed_at = null, draw_failures = 0
where link_cards.subject_kind = 'story'
  and link_cards.subject_id in (
    select stories.id from public.stories
    where stories.classic_author_id is not null
      and (stories.rating = '18_plus'
           or exists (select 1 from public.chapters
                      where chapters.story_id = stories.id and chapters.own_rating = '18_plus'
                        -- Published chapters only: a link picture never shows another, and the
                        -- index on published chapters answers it.
                        and chapters.status = 'published' and chapters.deleted_at is null)));
