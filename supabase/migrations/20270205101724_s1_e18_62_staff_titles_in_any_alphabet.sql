/*
 * S1-E18-62: nobody looks like staff, in any alphabet (SECURITY and SAFETY, 2 January 2027).
 *
 * What it changes:
 * 1. A name is cut into words in the same way in every alphabet. The marks that Arabic, Hebrew and
 *    the alphabets of India and Thailand write above and below letters no longer cut a word in two.
 * 2. Chinese, Japanese, Korean and Thai write words without spaces, so a title there counts
 *    anywhere in a name from two characters on (four in Thai). A short title that is also an
 *    everyday word keeps the rule "whole word", and Latin letters or digits beside it change nothing.
 * 3. The staff titles are listed in more languages. Staff can add or free one in Settings.
 * 4. Names that members already have stay as they are. Staff see the ones that hold a title on
 *    Staff › Settings › Reserved names, and decide.
 * Who calls it: check_handle() and check_pen_name(), through name_word_check(); space names, through
 * name_reserved_reason(); Settings calls admin_names_like_staff().
 * Tested in: supabase/tests/database/779-staff-titles.test.sql.
 */

/* ---------- 1. The words of a name ---------- */

create or replace function public.name_matching_words(name text) returns text[]
language sql stable set search_path = '' as $_$
  with folded as (
    select translate(public.username_skeleton(name), '34578@$!', 'eastbasi') as text
  ),
  -- S1-E18-62: signs that belong to a letter go, so they don't cut the word. The list after the
  -- letters is the punctuation of these alphabets, which does cut it.
  joined as (
    select regexp_replace(folded.text,
      '(?![[:alnum:]\u037E\u0387\u055A-\u055F\u0589\u05BE\u05C0\u05C3\u05F3\u05F4\u060C\u061B\u061F\u066A-\u066D\u06D4\u0964\u0965\u0E2F\u10FB])[\u0300-\u1FFF\u302A-\u302F\u3099\u309A]',
      '', 'g') as text
    from folded
  )
  select array[regexp_replace(joined.text, '[^[:alnum:]]', '', 'g')]
    || coalesce(
      array(
        select word
        from regexp_split_to_table(joined.text, '[^[:alnum:]]+') as words (word)
        where word <> ''
      ),
      '{}'
    )
  from joined;
$_$;
comment on function public.name_matching_words(text) is
  'Internal: the whole name and its words, folded for matching against reserved names and swearwords, in every alphabet (S1-E2-04, S1-E18-62).';

/* ---------- 2. Titles in alphabets without spaces ---------- */

/**
 * is_title_without_spaces: whether a title is long enough to count anywhere in a name, in an alphabet
 * that writes words without spaces.
 *
 * Input: title, as staff typed it. Returns: true for two or more Chinese, Japanese or Korean
 * characters, or four or more in Thai, Lao, Khmer or Burmese. Errors: none.
 * Who calls it: reserved_reason_of_words().
 */
create function public.is_title_without_spaces(title text) returns boolean
language sql immutable set search_path = '' as $$
  select (public.shortest_handle(title) = 2 and char_length(title) >= 2)
    or title ~ '^[\u0E00-\u0EFF\u1000-\u109F\u1780-\u17FF]{4,}$';
$$;
comment on function public.is_title_without_spaces(text) is
  'Internal: true for a title of at least two Chinese, Japanese or Korean characters, or four in Thai, Lao, Khmer or Burmese, where words stand without spaces (S1-E18-62).';
revoke all on function public.is_title_without_spaces(text) from public, anon, authenticated;

/**
 * reserved_reason_of_words: why a name can't be taken, from its folded words.
 *
 * Input: matching_words, from name_matching_words(): the whole name first. Returns: "staff" when it
 * holds a staff title, "system" when it is an address of the site, else null. Errors: none.
 * Who calls it: name_reserved_reason() for a new name, admin_names_like_staff() for the others.
 */
create function public.reserved_reason_of_words(matching_words text[]) returns text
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
  order by reserved.reason = 'staff' desc
  limit 1;
$$;
comment on function public.reserved_reason_of_words(text[]) is
  'Internal: staff when the words of a name hold a staff title, system when the name is an app address, else null (S1-E2-04, S1-E18-62).';
revoke all on function public.reserved_reason_of_words(text[]) from public, anon, authenticated;

create or replace function public.name_reserved_reason(name text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare
  matching_words text[] := public.name_matching_words(name);
  whole_name text := matching_words[1];
  reserved_reason text := public.reserved_reason_of_words(matching_words);
begin
  -- Step 1: staff titles and app addresses from reserved_names; staff wins when both match.
  if reserved_reason is not null then
    return reserved_reason;
  end if;
  -- Step 2: the brand names from settings, folded the same way, count as imitating staff.
  if exists (
    select 1
    from jsonb_array_elements_text(coalesce(public.setting_value('reserved_brand_words'), '[]')) as brand (word)
    cross join lateral (select (public.name_matching_words(brand.word))[1] as folded) as brand_form
    where brand_form.folded = any (matching_words)
      or (char_length(brand_form.folded) >= 6 and strpos(whole_name, brand_form.folded) > 0)
  ) then
    return 'staff';
  end if;
  return null;
end;
$$;

/* ---------- 3. The titles ---------- */

-- Anywhere in a name: each of these is a clear staff title.
insert into public.reserved_names (name, reason, match_rule)
select title, 'staff', 'anywhere' from unnest(array[
  -- Chinese: official, administrator, customer service, operations, reviewer, site owner, member of staff.
  -- The word for a forum's moderator stays a whole word (S1-E18-48): it also stands inside other words.
  '官方', '管理员', '管理員', '客服', '运营', '運營', '审核员', '審核員', '站长', '站長',
  '工作人员', '工作人員',
  -- Japanese: operations, administrator, staff, support, moderator, official account
  '運営', '管理人', '管理者', 'スタッフ', 'サポート', 'モデレーター', '公式アカウント',
  -- Korean: administrator, management team, operator, operations team, customer service, official
  -- account, moderator, staff
  '관리자', '관리팀', '운영자', '운영진', '운영팀', '고객센터', '고객지원', '공식계정', '모더레이터', '스태프',
  -- Thai: admin, system administrator, officer, support department
  'แอดมิน', 'ผู้ดูแลระบบ', 'เจ้าหน้าที่', 'ฝ่ายสนับสนุน',
  -- Russian, Bulgarian, Serbian and Ukrainian: moderator, administrator, administration, support
  'модератор', 'администратор', 'администрация', 'адміністратор', 'адміністрація', 'техподдержка',
  -- Greek: administrator
  'διαχειριστής', 'διαχειρίστρια',
  -- Arabic and Persian: site manager. The word for manager alone looks like the first name مدثر.
  'مدير الموقع', 'مدیر سایت',
  -- The other interface languages: moderator, administrator, customer service
  'moderador', 'moderateur', 'moderatrice', 'administrador', 'administrateur', 'administratrice',
  'amministratore', 'amministratrice', 'kundtjänst', 'kundenservice', 'kundeservice']) as titles (title)
on conflict (name) do update set match_rule = excluded.match_rule;

-- As a whole word: these are also everyday words, or too short to look for inside a longer one.
insert into public.reserved_names (name, reason, match_rule)
select title, 'staff', 'whole_word' from unnest(array[
  -- Thai: caretaker or administrator, team
  'ผู้ดูแล', 'ทีมงาน',
  -- Russian, Bulgarian, Serbian and Ukrainian: admin, support, official
  'админ', 'поддержка', 'официальный', 'официальная', 'официальное', 'поддръжка', 'официален', 'официална',
  'подршка', 'званични', 'адмін', 'підтримка', 'офіційний', 'офіційна',
  -- Greek: moderator, support, official
  'συντονιστής', 'υποστήριξη', 'επίσημος', 'επίσημη', 'επίσημο',
  -- Arabic, with and without the article: moderator, person in charge, manager, management, support,
  -- official, admin
  'مشرف', 'المشرف', 'مشرفة', 'المشرفة', 'مسؤول', 'المسؤول', 'المدير', 'إدارة', 'الإدارة', 'الدعم',
  'رسمي', 'الرسمي', 'الرسمية', 'أدمن',
  -- Persian and Urdu: support, official, admin, moderator
  'پشتیبانی', 'رسمی', 'ادمین', 'ناظر', 'ایڈمن', 'منتظم',
  -- Hebrew: manager, management, support, official, admin, moderator
  'מנהל', 'מנהלת', 'הנהלה', 'תמיכה', 'רשמי', 'רשמית', 'אדמין', 'מודרטור',
  -- Hindi: admin, moderator, administrator, official
  'एडमिन', 'मॉडरेटर', 'प्रशासक', 'व्यवस्थापक', 'आधिकारिक',
  -- Bengali: admin, moderator, administrator, official
  'অ্যাডমিন', 'মডারেটর', 'প্রশাসক', 'অফিসিয়াল',
  -- The other interface languages: support, official
  'soporte', 'suporte', 'supporto', 'kundendienst', 'officiel', 'officielle', 'ufficiale', 'offiziell',
  'offisiell', 'officiell']) as titles (title)
on conflict (name) do nothing;

/* ---------- 4. Names that members already have ---------- */

/**
 * admin_names_like_staff: members whose username or pen name holds a staff title, for staff to look at.
 *
 * Returns: one row for each such name: the account, which name it is and the name itself, in the order
 * of the alphabet. Staff accounts, deleted accounts and names that staff approved aren't in it.
 * Both names are public, so reading the list needs no line in the staff log. Nothing changes here:
 * staff open the account and decide there.
 * Who calls it: Staff › Settings › Reserved names, for staff who may see the settings.
 * Errors: insufficient_privilege for anybody else.
 */
create function public.admin_names_like_staff()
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
    and public.reserved_reason_of_words(public.name_matching_words(given.name)) = 'staff'
    and not public.name_is_approved(profiles.id, given.kind, given.name)
    and not public.is_any_staff_account(profiles.id)
  order by lower(given.name);
end;
$$;
comment on function public.admin_names_like_staff() is
  'Staff who may see the settings: members whose username or pen name holds a staff title and wasn''t approved. Changes nothing (S1-E18-62).';
revoke all on function public.admin_names_like_staff() from public, anon;
grant execute on function public.admin_names_like_staff() to authenticated;
