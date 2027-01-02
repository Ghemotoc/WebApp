/*
 * S1-E18-64: usernames are compared more evenly in every alphabet (SECURITY, 2 January 2027).
 *
 * What it changes:
 * 1. A name is compared in each way that it can be read: as it is, and with its capitals read in the
 *    Latin, the Cyrillic and the Greek alphabet (username_readings()).
 * 2. The check of staff titles, swearwords, the staff ending and names that are taken asks for each
 *    of these readings.
 * 3. A clear staff title with only digits beside it counts as that title. The column
 *    with_digits of reserved_names says which titles these are. Words that are also everyday words,
 *    such as team or editor, stay free with a digit.
 * 4. A title written without spaces can count at the start or the end of a word. The column at_edge
 *    says which titles do. Today it is 版主 (forum moderator), so 小说版主 is refused and 出版主编
 *    (editor in chief of a publisher) is accepted.
 * What stays: the saved form of a username (profiles.handle_skeleton). So no member's name changes,
 * and no two saved names can clash because of this file.
 * Who calls it: check_handle(), check_pen_name() and member_handle_problem(), through
 * name_word_check() and handle_is_taken(); Settings, through admin_names_like_staff().
 * Tested in: supabase/tests/database/781-usernames-compared-evenly.test.sql.
 */

/* ---------- 1. The ways to read a name ---------- */

/**
 * latin_capitals: a name with each capital of another alphabet that is drawn like a Latin capital (or
 * like a digit) written as that Latin capital. Accents are left out.
 *
 * Input: name, as typed. Returns: the name with its capitals in Latin; empty for no name. Errors: none.
 * Who calls it: username_readings() and handle_is_taken(). It reads confusable_characters, as
 * fold_look_alike_characters() does, but before the capitals become small letters.
 */
create function public.latin_capitals(name text) returns text
language sql stable security definer set search_path = '' as $$
  select coalesce(string_agg(coalesce(look_alikes.prototype_text, characters.character), ''
    order by characters.position), '')
  from regexp_split_to_table(
      public.strip_combining_marks(normalize(public.without_word_joiners(name), nfkc)), '')
    with ordinality as characters (character, position)
  left join public.confusable_characters as look_alikes
    on look_alikes.source_text = characters.character
    and characters.character !~ '[\u0001-\u007F]'
    and lower(characters.character) <> characters.character
    and look_alikes.prototype_text ~ '^[A-Za-z0-9]$';
$$;
comment on function public.latin_capitals(text) is
  'Internal: a name with the capitals of other alphabets written as the Latin capitals they are drawn like, for comparing names (Unicode TR39, S1-E18-64).';
revoke all on function public.latin_capitals(text) from public, anon, authenticated;

/**
 * username_readings: the ways a name can be read, for comparing it with other names and with lists.
 *
 * Input: name, as typed. Returns: the name itself, the name with Latin capitals, and, when it holds a
 * Cyrillic or Greek letter, the name with its capitals in that alphabet. Each reading once.
 * Errors: none.
 * Who calls it: reserved_reason_of_name(), name_reserved_reason(), name_has_listed_word(),
 * ends_with_staff_suffix() and handle_is_taken().
 */
create function public.username_readings(name text) returns text[]
language sql stable security definer set search_path = '' as $$
  with latin as materialized (select public.latin_capitals(name) as text)
  select array(
    select distinct reading.text
    from latin
    cross join lateral (values
      (coalesce(name, '')),
      (latin.text),
      (case when name ~ '[\u0400-\u052F]' then translate(latin.text, 'ABCEHIJKMOPSTXY3', 'АВСЕНІЈКМОРЅТХУЗ') end),
      (case when name ~ '[\u0370-\u03FF\u1F00-\u1FFF]' then translate(latin.text, 'ABCEHIKMNOPTXYZ', 'ΑΒϹΕΗΙΚΜΝΟΡΤΧΥΖ') end)
    ) as reading (text)
    where reading.text is not null
  );
$$;
comment on function public.username_readings(text) is
  'Internal: a name as typed and with its capitals read in Latin, Cyrillic or Greek, so names are compared the same way in every alphabet (S1-E18-64).';
revoke all on function public.username_readings(text) from public, anon, authenticated;

/* ---------- 2. Staff titles, also with digits ---------- */

alter table public.reserved_names add column with_digits boolean not null default false;
comment on column public.reserved_names.with_digits is
  'True for a clear staff title that also counts with only digits beside it. False for words that are everyday words too (S1-E18-64).';

-- Admin, support, staff and moderator, and the same titles in the other alphabets and languages.
update public.reserved_names set with_digits = true
where reason = 'staff' and name = any (array[
  'admin', 'support', 'suport', 'staff', 'mod', 'mods',
  'soporte', 'suporte', 'supporto', 'kundendienst',
  'админ', 'адмін', 'поддержка', 'поддръжка', 'подршка', 'підтримка',
  'συντονιστής', 'υποστήριξη',
  'مشرف', 'المشرف', 'مشرفة', 'المشرفة', 'الدعم', 'أدمن', 'پشتیبانی', 'ادمین', 'ایڈمن', 'ناظر', 'منتظم',
  'אדמין', 'תמיכה', 'מודרטור', 'एडमिन', 'मॉडरेटर', 'অ্যাডমিন', 'মডারেটর']);

alter table public.reserved_names add column at_edge boolean not null default false;
comment on column public.reserved_names.at_edge is
  'True for a title that counts at the start or the end of a word, in an alphabet without spaces (S1-E18-64).';

update public.reserved_names set at_edge = true where reason = 'staff' and name = '版主';

-- As before, with the titles that count at the edge of a word.
create or replace function public.reserved_reason_of_words(matching_words text[]) returns text
language sql stable security definer set search_path = '' as $$
  select reserved.reason
  from public.reserved_names as reserved
  where (reserved.match_rule = 'whole_name' and matching_words[1] = reserved.folded_name)
    or (reserved.match_rule <> 'whole_name' and reserved.folded_name = any (matching_words))
    or (reserved.match_rule = 'anywhere' and strpos(matching_words[1], reserved.folded_name) > 0
        and (char_length(reserved.folded_name) >= 6 or public.is_title_without_spaces(reserved.name)))
    -- A short title such as 公式 with only Latin letters or digits beside it.
    or (reserved.match_rule = 'whole_word' and public.is_title_without_spaces(reserved.name)
        and regexp_replace(matching_words[1], '[a-z0-9]', '', 'g') = reserved.folded_name)
    -- S1-E18-64: a title that counts at the start or the end of a word, letters a to z and digits
    -- beside it left out.
    or (reserved.at_edge and exists (
      select 1 from unnest(matching_words) as part (word)
      cross join lateral (select btrim(part.word, 'abcdefghijklmnopqrstuvwxyz0123456789') as text) as plain
      where starts_with(plain.text, reserved.folded_name)
        or right(plain.text, char_length(reserved.folded_name)) = reserved.folded_name))
  order by reserved.reason = 'staff' desc
  limit 1;
$$;

/**
 * words_without_edge_digits: a name without the digits at the start, at the end or on both sides of
 * each word, one text for each of the three.
 *
 * Input: name, as typed. Returns: three texts. Errors: none. Who calls it: reserved_reason_of_name().
 */
create function public.words_without_edge_digits(name text) returns text[]
language sql immutable set search_path = '' as $$
  -- Digits of the Latin, Arabic, Persian, Hindi and Bengali way of writing. An underscore parts words.
  with cut as (
    select regexp_replace(typed.text, '(^|[^[:alnum:]])[0-9٠-٩۰-۹०-९০-৯]+', '\1', 'g') as at_start,
           regexp_replace(typed.text, '[0-9٠-٩۰-۹०-९০-৯]+($|[^[:alnum:]])', '\1', 'g') as at_end
    from (select normalize(coalesce(name, ''), nfkc) as text) as typed
  )
  select array[cut.at_start, cut.at_end,
    regexp_replace(cut.at_start, '[0-9٠-٩۰-۹०-९০-৯]+($|[^[:alnum:]])', '\1', 'g')]
  from cut;
$$;
comment on function public.words_without_edge_digits(text) is
  'Internal: a name without the digits at the edges of its words, for staff titles with a number beside them (S1-E18-64).';
revoke all on function public.words_without_edge_digits(text) from public, anon, authenticated;

/**
 * reserved_reason_of_name: why the list of reserved names refuses a name, in any of its readings.
 *
 * Input: name, as typed. Returns: "staff" when it holds a staff title, "system" when it is an address
 * of the site, else null; staff wins. Errors: none.
 * Who calls it: name_reserved_reason() for a new name, admin_names_like_staff() for the others.
 */
create function public.reserved_reason_of_name(name text) returns text
language sql stable security definer set search_path = '' as $$
  with readings as materialized (
    select reading.text from unnest(public.username_readings(name)) as reading (text)
  ),
  reasons as (
    -- Step 1: each reading against the whole list.
    select public.reserved_reason_of_words(public.name_matching_words(readings.text)) as reason
    from readings
    union all
    -- Step 2: each reading without the digits beside a word, against the clear staff titles.
    select reserved.reason
    from readings
    cross join lateral unnest(public.words_without_edge_digits(readings.text)) as plain (text)
    cross join lateral (select public.name_matching_words(plain.text) as words offset 0) as matching
    join public.reserved_names as reserved
      on reserved.with_digits and reserved.folded_name = any (matching.words)
    where plain.text <> readings.text
  )
  select reasons.reason from reasons where reasons.reason is not null
  order by reasons.reason = 'staff' desc limit 1;
$$;
comment on function public.reserved_reason_of_name(text) is
  'Internal: staff when a name holds a staff title in any of its readings, system when it is an app address, else null (S1-E18-64).';
revoke all on function public.reserved_reason_of_name(text) from public, anon, authenticated;

create or replace function public.name_reserved_reason(name text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare
  reserved_reason text := public.reserved_reason_of_name(name);
begin
  -- Step 1: staff titles and app addresses from reserved_names; staff wins when both match.
  if reserved_reason is not null then
    return reserved_reason;
  end if;
  -- Step 2: the brand names from settings, folded the same way, count as imitating staff.
  if exists (
    with forms as materialized (
      select public.name_matching_words(reading.text) as words
      from unnest(public.username_readings(name)) as reading (text)
    ),
    brand_form as materialized (
      select (public.name_matching_words(brand.word))[1] as folded
      from jsonb_array_elements_text(coalesce(public.setting_value('reserved_brand_words'), '[]')) as brand (word)
    )
    select 1
    from forms
    cross join brand_form
    where brand_form.folded = any (forms.words)
      or (char_length(brand_form.folded) >= 6 and strpos(forms.words[1], brand_form.folded) > 0)
  ) then
    return 'staff';
  end if;
  return null;
end;
$$;

/* ---------- 3. Swearwords and the staff ending ---------- */

create or replace function public.name_has_listed_word(name text) returns boolean
language sql stable security definer set search_path = '' as $$
  -- "materialized" keeps Postgres from working the words out again for every row of the list.
  with forms as materialized (
    select public.name_matching_words(reading.text) as words
    from unnest(public.username_readings(name)) as reading (text)
  )
  select exists (
    select 1
    from public.username_word_lists as listed, forms
    where listed.folded_word <> ''
      and (
        listed.folded_word = any (forms.words)
        or (listed.match_rule = 'anywhere' and char_length(listed.folded_word) >= 4
            and strpos(forms.words[1], listed.folded_word) > 0)
      )
  );
$$;

create or replace function public.ends_with_staff_suffix(candidate text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare
  suffix text := public.username_skeleton(coalesce(public.setting_value('staff_handle_suffix') #>> '{}', ''));
begin
  if suffix = '' or candidate is null then
    return false;
  end if;
  return exists (
    select 1 from unnest(public.username_readings(candidate)) as reading (text)
    where right(public.username_skeleton(reading.text), char_length(suffix)) = suffix);
end;
$$;

/* ---------- 4. Names that are taken ---------- */

/**
 * handle_is_taken: whether another member already has a username that looks the same.
 *
 * Input: candidate, as typed; except_user_id, the account whose own name doesn't count (null counts
 * every account). Returns: true or false. Errors: none.
 * Who calls it: check_handle() and member_handle_problem().
 */
create function public.handle_is_taken(candidate text, except_user_id uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare
  -- Worked out once, so the unique index on handle_skeleton finds the member at any size.
  looks text[] := array(select public.username_skeleton(reading.text)
                        from unnest(public.username_readings(candidate)) as reading (text));
  latin text := public.latin_capitals(candidate);
  latin_look text := public.username_skeleton(latin);
  other_alphabets text[] := array[
    public.username_skeleton(translate(latin, 'ABCEHIJKMOPSTXY3', 'АВСЕНІЈКМОРЅТХУЗ')),
    public.username_skeleton(translate(latin, 'ABCEHIKMNOPTXYZ', 'ΑΒϹΕΗΙΚΜΝΟΡΤΧΥΖ'))];
begin
  -- Step 1: a member whose name looks like one of the readings.
  if exists (
    select 1 from public.profiles
    where profiles.handle_skeleton = any (looks) and profiles.id is distinct from except_user_id
  ) then
    return true;
  end if;
  -- Step 2: a name in capitals can look like a whole name in another alphabet. The forms find the
  -- member; then the two names must be drawn the same, capitals included.
  return exists (
    select 1 from (
      select profiles.handle from public.profiles
      where profiles.handle_skeleton = any (other_alphabets) and profiles.id is distinct from except_user_id
      offset 0
    ) as found
    where public.username_skeleton(public.latin_capitals(found.handle)) = latin_look
  );
end;
$$;
comment on function public.handle_is_taken(text, uuid) is
  'Internal: whether another member has a username that looks the same, in any reading of its capitals; one account can be left out (S1-E18-64).';
revoke all on function public.handle_is_taken(text, uuid) from public, anon, authenticated;

create or replace function public.check_handle(candidate text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare
  caller_id uuid := (select auth.uid());
  word_outcome text;
begin
  -- Step 1: length in characters (code points), the same count the form uses. Two are enough in
  -- Chinese, Japanese and Korean (S1-E18-48).
  if coalesce(char_length(candidate), 0) < public.shortest_handle(candidate) then
    return 'too_short';
  end if;
  if char_length(candidate) > 30 then
    return 'too_long';
  end if;
  -- Step 2: characters used to fake names, then spaces (a username is one word).
  if public.has_invisible_characters(candidate) then
    return 'invisible_characters';
  end if;
  if candidate ~ '[[:space:]\u00A0\u2000-\u200A\u202F\u205F\u3000]' then
    return 'spaces';
  end if;
  -- Step 2b: the staff ending (the setting staff_handle_suffix) belongs to
  -- staff accounts only, look-alikes included; the word elsewhere in a name is fine (Robert,
  -- 1 Dec 2026, 10:29 UTC; S1-E2-07c). No moderator approval lifts it.
  if public.ends_with_staff_suffix(candidate) then
    return 'looks_like_staff';
  end if;
  -- Step 3: staff, brand and swearwords, unless a moderator approved this exact name.
  word_outcome := public.name_word_check(caller_id, 'handle', candidate);
  if word_outcome <> 'ok' then
    return word_outcome;
  end if;
  -- Step 4: someone else's name that looks the same.
  if public.handle_is_taken(candidate, caller_id) then
    return 'taken';
  end if;
  return 'ok';
end;
$$;

create or replace function public.member_handle_problem(target_user_id uuid, candidate text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare
  outcome text := public.check_handle(candidate);
begin
  -- check_handle() compares against everyone but the caller (here the staff member), so a
  -- "taken" answer is read again against everyone but the member.
  if outcome = 'taken' and not public.handle_is_taken(candidate, target_user_id) then
    return null;
  end if;
  return nullif(outcome, 'ok');
end;
$$;

/* ---------- 5. Names that members already have ---------- */

-- The same list for staff as before, with the readings and the digits.
create or replace function public.admin_names_like_staff()
returns table (user_id uuid, name_kind text, name text)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.staff_may('settings', 'view') then
    raise exception 'Only staff can see these names.' using errcode = 'insufficient_privilege';
  end if;
  return query
  select profiles.id, given.kind, given.name
  from public.profiles
  cross join lateral (values ('handle', profiles.handle), ('pen_name', profiles.pen_name)) as given (kind, name)
  where profiles.deleted_at is null and given.name is not null
    and public.reserved_reason_of_name(given.name) = 'staff'
    and not public.name_is_approved(profiles.id, given.kind, given.name)
    and not public.is_any_staff_account(profiles.id)
  order by lower(given.name);
end;
$$;
