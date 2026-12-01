/*
 * S1-E11-47: the Users list on the list pattern (staff redesign, approved by Robert, 27 Nov 2026).
 *
 * admin_list_accounts() gains the filters and the sort of its "Filter and sort" panel: country,
 * age group, joined since, last seen since, and newest, oldest or last seen first. Still the
 * owner and admins only, in a staff session; still every page read logged as a sensitive read,
 * now with the filters it used; still the age group only, never a year of birth, and the email
 * masked (architecture 1.8.3; S1-E11-47: "Age group only", "Emails masked until Show, logged").
 * The new arguments come last, all optional, so a call with the old three still works; the old
 * signature is dropped because Postgres treats a longer argument list as another function.
 * Who calls it: src/features/staff/api/accountList.ts (useAccountList). It calls
 * account_state(), age_band_from_birth(), account_last_used_on(), mask_email() and
 * log_staff_action().
 */
drop function public.admin_list_accounts(integer, integer, public.account_status);

/**
 * admin_list_accounts(): one page of accounts for Staff › Users.
 * Inputs: page_number (1 or more), page_size (1 to 100), and the optional filters: status
 *   (null: every state but deleted), country (ISO 3166-1 alpha-2), age group, joined on or after,
 *   last used on or after; sort_order 'newest' (the default), 'oldest' or 'last_seen'.
 * Returns: the rows of that page, each with the total that match, for the pager.
 * Errors: insufficient_privilege (hint not_allowed) for anyone but the owner and admins;
 *   invalid_parameter_value (hint refused) for a silly page or an unknown sort.
 */
create function public.admin_list_accounts(
  page_number integer default 1,
  page_size integer default 5,
  status_filter public.account_status default null,
  country_filter text default null,
  age_band_filter public.age_band default null,
  joined_since date default null,
  seen_since date default null,
  sort_order text default 'newest'
)
returns table (user_id uuid, handle text, pen_name text, email_masked text, country_code text,
  age_band public.age_band, joined_at timestamptz, last_used_on date,
  account_status public.account_status, sanction_kinds public.sanction_kind[],
  open_case_count integer, total_count bigint)
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- Today in Romania, so the age group matches what age_band() says elsewhere.
  today date := (now() at time zone 'Europe/Bucharest')::date;
begin
  -- Step 1: the owner and admins only, in a staff session (staff_may checks the session).
  if not (public.staff_may('users', 'view')
          and (public.is_staff('owner') or public.is_staff('admin'))) then
    raise exception 'Only the owner and admins can list every account.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: a page that makes sense; a huge page would be an export by another name.
  if page_number is null or page_number < 1 or page_size is null or page_size not between 1 and 100
     or sort_order is null or sort_order not in ('newest', 'oldest', 'last_seen') then
    raise exception 'Ask for page 1 or later, with 1 to 100 accounts a page, sorted by newest, oldest or last seen.'
      using errcode = 'invalid_parameter_value', hint = 'refused';
  end if;

  -- Step 3: the list itself is a sensitive read: who looked, which page and which filters
  -- (architecture 1.8.3).
  perform public.log_staff_action('sensitive_read.account_list', 'profiles',
    'page ' || page_number::text || ', ' || page_size::text || ' a page'
      || coalesce(', status ' || status_filter::text, '')
      || coalesce(', country ' || upper(country_filter), '')
      || coalesce(', age group ' || age_band_filter::text, '')
      || coalesce(', joined since ' || joined_since::text, '')
      || coalesce(', seen since ' || seen_since::text, '')
      -- The default order isn't named, so a plain read logs as it always has.
      || case when sort_order <> 'newest' then ', ' || sort_order else '' end);

  -- Step 4: work out each account's status, age group and last day of use once, keep the ones
  -- the filters ask for (no status: everything but deleted), count them for the pager, and
  -- return one page in the order asked for.
  return query
    with stated as (
      select profiles.*,
             public.account_state(profiles.id) as state,
             coalesce(public.age_band_from_birth(profiles.birth_year, profiles.birth_month,
               profiles.age_check_result, today), 'unknown'::public.age_band) as band,
             public.account_last_used_on(profiles.id) as used_on
      from public.profiles
    ),
    matching as (
      select stated.*, count(*) over () as matching_count
      from stated
      where ((status_filter is null and stated.state <> 'deleted') or stated.state = status_filter)
        and (country_filter is null or stated.country_code = upper(country_filter))
        and (age_band_filter is null or stated.band = age_band_filter)
        and (joined_since is null or stated.created_at >= joined_since::timestamptz)
        and (seen_since is null or stated.used_on >= seen_since)
    )
    select matching.id,
           matching.handle,
           matching.pen_name,
           public.mask_email(users.email),
           matching.country_code,
           matching.band,
           matching.created_at,
           matching.used_on,
           matching.state,
           coalesce((select array_agg(distinct sanctions.kind) from public.sanctions
                     where sanctions.user_id = matching.id), '{}'),
           (select count(*)::integer from public.cases
            where cases.user_id = matching.id and cases.status = 'open'
              and public.may_see_case(cases.is_safeguarding)),
           matching.matching_count
    from matching
    left join auth.users on users.id = matching.id
    order by
      -- Last seen first puts accounts never used at the end.
      case when sort_order = 'last_seen' then matching.used_on end desc nulls last,
      case when sort_order = 'oldest' then matching.created_at end asc,
      matching.created_at desc,
      matching.id
    limit page_size
    offset (page_number - 1) * page_size;
end;
$$;

comment on function public.admin_list_accounts(integer, integer, public.account_status, text,
  public.age_band, date, date, text) is
  'Accounts a page at a time for the owner and admins: by status (deleted left out unless asked for), country, age group, joined since and last seen since, newest, oldest or last seen first; each page read logged with its filters (Staff › Users, 26 Nov 2026; S1-E11-47).';

revoke all on function public.admin_list_accounts(integer, integer, public.account_status, text,
  public.age_band, date, date, text) from public;
grant execute on function public.admin_list_accounts(integer, integer, public.account_status, text,
  public.age_band, date, date, text) to authenticated;
