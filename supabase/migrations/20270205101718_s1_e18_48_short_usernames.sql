/*
 * S1-E18-48: usernames and pen names as people write them in more alphabets (TECHNOLOGY, 1 January
 * 2027).
 *
 * What it changes:
 * 1. A username of two characters is accepted when it is written in Chinese, Japanese or Korean
 *    only, because two characters are a whole name there (作者). Everywhere else it stays three.
 * 2. Persian, Hindi, Bengali and their neighbors need an invisible joining sign inside some words.
 *    It is accepted between the letters that need it, and refused anywhere else, as before.
 * 3. That sign never makes two names different: the look-alike form and the web address leave it
 *    out.
 * 4. The staff titles that nobody may use are listed in Chinese, Japanese and Korean too.
 * Who calls it: the sign-up form, setup and Settings, through check_handle() and check_pen_name().
 * The form holds the same two rules in src/features/account/lib/nameRules.ts.
 * Tested in: supabase/tests/database/772-short-usernames.test.sql.
 */

/* ---------- 1. How short a username can be ---------- */

create function public.shortest_handle(name text) returns integer
language sql immutable set search_path = '' as $$
  -- Chinese characters (々 and 〇 included), hiragana, katakana and whole Korean syllables.
  select case when coalesce(name, '') ~
    '^[\u3005\u3007\u3041-\u3096\u30A1-\u30FA\u30FC\u3400-\u4DBF\u4E00-\u9FFF\uAC00-\uD7A3\uF900-\uFAFF\U00020000-\U000323AF]+$'
    then 2 else 3 end;
$$;
comment on function public.shortest_handle(text) is
  'Internal: the fewest characters a username may have: 2 when it is written in Chinese, Japanese or Korean only, otherwise 3 (S1-E18-48). Used by check_handle() and the rule on profiles.';

alter table public.profiles drop constraint profiles_handle_length;
alter table public.profiles add constraint profiles_handle_length check (
  handle is null or (char_length(handle) >= public.shortest_handle(handle) and char_length(handle) <= 30));

/* ---------- 2. The joining sign inside a word ---------- */

create function public.without_word_joiners(name text) returns text
language sql immutable set search_path = '' as $$
  -- The signs are U+200C (keeps two letters apart) and U+200D (joins them). They are taken out only
  -- where a word needs them, so what is left over is a sign that hides (Unicode Annex 31, part 2.3).
  select regexp_replace(regexp_replace(regexp_replace(coalesce(name, ''),
    -- Step 1: between two letters of the Arabic alphabet, as in Persian: only the first sign.
    '([\u0620-\u064A\u066E-\u06D3\u06D5\u06EE\u06EF\u06FA-\u06FF\u0750-\u077F\u08A0-\u08C7])\u200C(?=[\u0620-\u064A\u066E-\u06D3\u06D5\u06EE\u06EF\u06FA-\u06FF\u0750-\u077F\u08A0-\u08C7])', '\1', 'g'),
    -- Step 2: in the alphabets of India and Sri Lanka, between the mark that ends a letter's
    -- vowel and the next letter: both signs.
    '([\u094D\u09CD\u0A4D\u0ACD\u0B4D\u0BCD\u0C4D\u0CCD\u0D4D\u0DCA])[\u200C\u200D](?=[\u0904-\u0939\u0985-\u09B9\u0A05-\u0A39\u0A85-\u0AB9\u0B05-\u0B39\u0B85-\u0BB9\u0C05-\u0C39\u0C85-\u0CB9\u0D05-\u0D39\u0D85-\u0DC6])', '\1', 'g'),
    -- Step 3: in Bengali, after the letter ra and before that mark (র‍্য).
    '(\u09B0)\u200D(?=\u09CD)', '\1', 'g');
$$;
comment on function public.without_word_joiners(text) is
  'Internal: a name without the invisible joining signs that Persian and the alphabets of India need inside a word. A sign anywhere else stays, so has_invisible_characters() still finds it (S1-E18-48).';

create or replace function public.has_invisible_characters(name text) returns boolean
language sql immutable set search_path = '' as $_$
  -- S1-E18-48: the joining signs that a word needs are taken out first. What is left is judged as before.
  select checked.name ~ (
      '[\u0001-\u001F\u007F-\u009F\u00AD\u034F\u061C\u115F\u1160\u17B4\u17B5\u180B-\u180F'
      || '\u200B\u200C\u200E\u200F\u2028-\u202E\u2060-\u206F\u3164\uFE00-\uFE0E\uFEFF\uFFA0'
      || '\uFFF0-\uFFFB\U000E0000-\U000E007F\U000E0100-\U000E01EF]'
    )
    -- A joiner at either end or touching a letter, digit or space hides between ordinary letters.
    or checked.name ~ '(^|[[:alnum:][:space:]])\u200D|\u200D($|[[:alnum:][:space:]])'
    -- The emoji variation selector only ever follows a symbol.
    or checked.name ~ '(^|[[:alnum:][:space:]])\uFE0F'
  from (select public.without_word_joiners(name) as name) as checked;
$_$;
comment on function public.has_invisible_characters(text) is
  'True when a name holds invisible or control characters used to fake names; the joining sign inside a word that needs it isn''t one (S1-E2-04, S1-E18-48).';

create or replace function public.name_slug(name text) returns text
language sql stable set search_path = '' as $$
  -- S1-E18-48: without the joining signs, so two names that differ only by one count as the same.
  select public.strip_combining_marks(
    public.fold_look_alike_characters(public.strip_combining_marks(
      lower(normalize(public.without_word_joiners(name), nfkc))))
  );
$$;
comment on function public.name_slug(text) is
  'The web-address form of a username: NFKC, lower case, accents and look-alikes folded, joining signs left out (S1-E2-04, S1-E18-48).';

/* ---------- 3. The check of a username ---------- */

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
  if exists (
    select 1 from public.profiles
    where profiles.handle_skeleton = public.username_skeleton(candidate)
      and profiles.id is distinct from caller_id
  ) then
    return 'taken';
  end if;
  return 'ok';
end;
$$;
comment on function public.check_handle(text) is
  'Says whether a username is allowed for the signed-in person, and why not (S1-E2-04; two characters in Chinese, Japanese and Korean, S1-E18-48).';

/* ---------- 4. Staff titles in Chinese, Japanese and Korean ---------- */

-- Refused as a whole word of the name, like the short titles in other languages. Staff can add more
-- in Settings.
insert into public.reserved_names (name, reason, match_rule)
select title, 'staff', 'whole_word' from unnest(array[
  -- official, management, administrator, moderator, support, operations
  '官方', '管理', '管理员', '管理員', '版主', '客服', '运营', '運營',
  '公式', '運営', '管理人', '管理者', 'スタッフ', 'サポート',
  '공식', '관리자', '운영자', '운영진', '고객센터']) as titles (title)
on conflict (name) do nothing;
