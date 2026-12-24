-- Safety for each new language, part 1 (story S1-E18-04): the word lists, and what a language needs
-- before it opens.
--
-- What it does, top to bottom:
--   1. the two word lists (names, and the comment nudge) accept every interface language;
--   2. the nudge words of the eight new languages (the name words are in the next migration, written
--      by scripts/build-word-list-migration.ts);
--   3. each language says in which countries most of its readers live, and whether staff checked
--      the report texts in it;
--   4. language_opening_checks(): what each interface language still lacks, for the staff page;
--   5. admin_set_language_status() refuses to open a language that lacks any of it, and
--      admin_check_report_texts() records the check.
--
-- Why: a member who reads the site in a language must be able to report, understand a decision and
-- find help in it (the settled conditions of S1-E18-04, 23 Dec 2026). Nothing here hides or removes
-- a text, and names that exist already don't change (rule 19: no automated text moderation).

/* ---------- 1. Every interface language may have word lists ---------- */

-- A list belongs to a row of languages, so a new language needs no change here.
alter table public.username_word_lists drop constraint username_word_lists_language_is_known;
alter table public.username_word_lists add constraint username_word_lists_language_fkey
  foreign key (language) references public.languages (code);
alter table public.comment_nudge_words drop constraint comment_nudge_words_language_is_known;
alter table public.comment_nudge_words add constraint comment_nudge_words_language_fkey
  foreign key (language) references public.languages (code);

/**
 * admin_add_name_word: adds a word to one language's list for usernames and pen names (S1-E11-03).
 * S1-E18-04: any interface language, not only Romanian and English. Inputs, result and errors stay.
 */
create or replace function public.admin_add_name_word(word_language text, new_word text, how_it_matches text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  added_id uuid;
begin
  perform public.require_settings_staff();
  if btrim(coalesce(new_word, '')) = '' or not public.is_interface_language(word_language) then
    raise exception 'Type a word and pick a language of the site.' using errcode = 'check_violation';
  end if;
  if exists (select 1 from public.username_word_lists
             where language = word_language and lower(word) = lower(btrim(new_word))) then
    raise exception 'That word is already on the list.' using errcode = 'unique_violation';
  end if;
  insert into public.username_word_lists (language, word, match_rule)
  values (word_language, btrim(new_word), how_it_matches)
  returning id into added_id;
  perform public.log_staff_action('settings.name_word_added', 'username_word_lists', added_id::text, null, null,
    null, jsonb_build_object('language', word_language, 'word', btrim(new_word), 'match_rule', how_it_matches));
  return added_id;
end;
$$;

/**
 * admin_add_nudge_word: adds a phrase to one language's comment nudge list (ADMIN-2, part d3).
 * S1-E18-04: any interface language, not only Romanian and English. Inputs, result and errors stay.
 */
create or replace function public.admin_add_nudge_word(word_language text, new_phrase text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  clean_phrase text := btrim(coalesce(new_phrase, ''));
  added_id uuid;
begin
  perform public.require_settings_staff();
  -- Step 1: a phrase of 1 to 60 characters, in the list of a language of the site.
  if clean_phrase = '' or char_length(clean_phrase) > 60
     or not public.is_interface_language(word_language) then
    raise exception 'Type a word or phrase of up to 60 characters and pick a language of the site.'
      using errcode = 'check_violation';
  end if;
  if exists (select 1 from public.comment_nudge_words
             where language = word_language and lower(phrase) = lower(clean_phrase)) then
    raise exception 'That phrase is already on the list.' using errcode = 'unique_violation';
  end if;
  -- Step 2: add it and log it in the same transaction.
  insert into public.comment_nudge_words (language, phrase)
  values (word_language, clean_phrase)
  returning id into added_id;
  perform public.log_staff_action('settings.nudge_word_added', 'comment_nudge_words', added_id::text, null, null,
    null, jsonb_build_object('language', word_language, 'phrase', clean_phrase));
  return added_id;
end;
$$;

/* ---------- 2. The words that ask "Still want to send this?" ---------- */

-- The same kind of phrases as the English list, written for each language. A phrase whose single
-- word is harmless in another language is longer here ("du er grim", because "grim" is English too).
-- The check runs in the commenter's browser and never blocks, keeps or reports anything.
insert into public.comment_nudge_words (language, phrase) values
  ('sv', 'ta livet av dig'),
  ('sv', 'gå och dö'),
  ('sv', 'dö i en eld'),
  ('sv', 'ingen gillar dig'),
  ('sv', 'du är värdelös'),
  ('sv', 'du är patetisk'),
  ('sv', 'du suger'),
  ('sv', 'dum i huvudet'),
  ('sv', 'korkad'),
  ('sv', 'idioter'),
  ('sv', 'håll käften'),
  ('sv', 'håll truten'),
  ('sv', 'fula dig'),
  ('sv', 'du är ful'),
  ('sv', 'jag hatar dig'),
  ('sv', 'skräp'),
  ('sv', 'sluta skriva'),
  ('sv', 'sämsta författaren'),
  ('sv', 'förlorare'),
  ('sv', 'äcklig'),
  ('nb', 'ta livet av deg'),
  ('nb', 'gå og dø'),
  ('nb', 'ingen liker deg'),
  ('nb', 'du er verdiløs'),
  ('nb', 'du er patetisk'),
  ('nb', 'du suger'),
  ('nb', 'teit'),
  ('nb', 'tosk'),
  ('nb', 'hold kjeft'),
  ('nb', 'hold munn'),
  ('nb', 'du er stygg'),
  ('nb', 'jeg hater deg'),
  ('nb', 'søppel'),
  ('nb', 'slutt å skrive'),
  ('nb', 'verste forfatteren'),
  ('nb', 'din taper'),
  ('nb', 'ekkel'),
  ('da', 'tag livet af dig'),
  ('da', 'gå ud og dø'),
  ('da', 'ingen kan lide dig'),
  ('da', 'du er værdiløs'),
  ('da', 'du er patetisk'),
  ('da', 'du er dum'),
  ('da', 'åndssvag'),
  ('da', 'hold kæft'),
  ('da', 'hold mund'),
  ('da', 'du er grim'),
  ('da', 'jeg hader dig'),
  ('da', 'affald'),
  ('da', 'stop med at skrive'),
  ('da', 'værste forfatter'),
  ('da', 'klamme'),
  ('de', 'bring dich um'),
  ('de', 'geh sterben'),
  ('de', 'niemand mag dich'),
  ('de', 'du bist wertlos'),
  ('de', 'du bist erbärmlich'),
  ('de', 'du nervst'),
  ('de', 'dumm'),
  ('de', 'du bist blöd'),
  ('de', 'dummkopf'),
  ('de', 'halt die klappe'),
  ('de', 'halt den mund'),
  ('de', 'halt die fresse'),
  ('de', 'du bist hässlich'),
  ('de', 'ich hasse dich'),
  ('de', 'du bist müll'),
  ('de', 'hör auf zu schreiben'),
  ('de', 'schlechtester autor'),
  ('de', 'schlechteste autorin'),
  ('de', 'versager'),
  ('de', 'versagerin'),
  ('de', 'widerlich'),
  ('fr', 'tue-toi'),
  ('fr', 'va mourir'),
  ('fr', 'va crever'),
  ('fr', 'personne ne t''aime'),
  ('fr', 'tu ne vaux rien'),
  ('fr', 'tu es pathétique'),
  ('fr', 't''es pathétique'),
  ('fr', 't''es nul'),
  ('fr', 't''es nulle'),
  ('fr', 'tu es nul'),
  ('fr', 'tu es nulle'),
  ('fr', 'stupide'),
  ('fr', 'débile'),
  ('fr', 'crétin'),
  ('fr', 'crétine'),
  ('fr', 'abruti'),
  ('fr', 'abrutie'),
  ('fr', 'ferme-la'),
  ('fr', 'ta gueule'),
  ('fr', 'tais-toi'),
  ('fr', 'tu es moche'),
  ('fr', 't''es moche'),
  ('fr', 'je te déteste'),
  ('fr', 'ordure'),
  ('fr', 'arrête d''écrire'),
  ('fr', 'pire auteur'),
  ('fr', 'pire autrice'),
  ('es', 'mátate'),
  ('es', 'suicídate'),
  ('es', 'muérete'),
  ('es', 'nadie te quiere'),
  ('es', 'no vales nada'),
  ('es', 'das pena'),
  ('es', 'das asco'),
  ('es', 'eres patético'),
  ('es', 'eres patética'),
  ('es', 'estúpido'),
  ('es', 'estúpida'),
  ('es', 'imbécil'),
  ('es', 'eres tonto'),
  ('es', 'eres tonta'),
  ('es', 'fracasado'),
  ('es', 'fracasada'),
  ('es', 'cállate'),
  ('es', 'eres feo'),
  ('es', 'eres fea'),
  ('es', 'te odio'),
  ('es', 'eres basura'),
  ('es', 'deja de escribir'),
  ('es', 'el peor escritor'),
  ('es', 'la peor escritora'),
  ('it', 'ammazzati'),
  ('it', 'ucciditi'),
  ('it', 'vai a morire'),
  ('it', 'non piaci a nessuno'),
  ('it', 'non vali niente'),
  ('it', 'sei patetico'),
  ('it', 'sei patetica'),
  ('it', 'fai schifo'),
  ('it', 'stupido'),
  ('it', 'stupida'),
  ('it', 'idiota'),
  ('it', 'cretino'),
  ('it', 'cretina'),
  ('it', 'deficiente'),
  ('it', 'sfigato'),
  ('it', 'sfigata'),
  ('it', 'stai zitto'),
  ('it', 'stai zitta'),
  ('it', 'sei brutto'),
  ('it', 'sei brutta'),
  ('it', 'ti odio'),
  ('it', 'sei spazzatura'),
  ('it', 'smetti di scrivere'),
  ('it', 'peggior scrittore'),
  ('it', 'peggior scrittrice'),
  ('pt', 'mate-se'),
  ('pt', 'se mata'),
  ('pt', 'mata-te'),
  ('pt', 'vai morrer'),
  ('pt', 'ninguém gosta de você'),
  ('pt', 'ninguém gosta de ti'),
  ('pt', 'você não vale nada'),
  ('pt', 'não vales nada'),
  ('pt', 'você é patético'),
  ('pt', 'você é patética'),
  ('pt', 'és patético'),
  ('pt', 'és patética'),
  ('pt', 'seu burro'),
  ('pt', 'sua burra'),
  ('pt', 'és burro'),
  ('pt', 'és burra'),
  ('pt', 'imbecil'),
  ('pt', 'otário'),
  ('pt', 'otária'),
  ('pt', 'cala a boca'),
  ('pt', 'cala-te'),
  ('pt', 'você é feio'),
  ('pt', 'você é feia'),
  ('pt', 'és feio'),
  ('pt', 'és feia'),
  ('pt', 'te odeio'),
  ('pt', 'odeio-te'),
  ('pt', 'você é um lixo'),
  ('pt', 'és um lixo'),
  ('pt', 'pare de escrever'),
  ('pt', 'para de escrever'),
  ('pt', 'pior escritor'),
  ('pt', 'pior escritora')
on conflict do nothing;

/* ---------- 3. What staff and the site know about each language ---------- */

alter table public.languages
  add column reader_countries text[] not null default '{}',
  add column are_report_texts_checked boolean not null default false,
  add constraint languages_reader_countries_are_iso
    check (array_to_string(reader_countries, ',') ~ '^([A-Z]{2}(,[A-Z]{2})*)?$');
comment on column public.languages.reader_countries is
  'The countries where most readers of this language live. Each needs its help numbers before the language opens (S1-E18-04).';
comment on column public.languages.are_report_texts_checked is
  'Staff checked the report form, the reasons, the decision notice and the appeal in this language (S1-E18-04).';

update public.languages set reader_countries = countries.codes
from (values
  ('sv', '{SE}'::text[]), ('nb', '{NO}'), ('da', '{DK}'), ('de', '{DE,AT}'), ('fr', '{FR}'),
  ('es', '{ES,MX}'), ('it', '{IT}'), ('pt', '{BR,PT}'), ('ro', '{RO}'), ('en', '{IE,GB,US}')
) as countries (code, codes)
where languages.code = countries.code;
-- English and Romanian are open and every text is written in them.
update public.languages set are_report_texts_checked = true where code in ('en', 'ro');

/* ---------- 4. What a language still lacks ---------- */

/**
 * language_countries_without_help: the countries of a language whose help numbers are missing.
 * Input: language_code. Returns: country codes, an empty list when nothing is missing (or when no
 *   country is named for the language). A country needs an emergency number, a helpline for children
 *   and a place to report images of child abuse. Errors: none.
 * Where it fits: language_opening_checks() and admin_set_language_status().
 */
create function public.language_countries_without_help(language_code text)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(array_agg(country order by country), '{}')
  from public.languages, unnest(languages.reader_countries) as country
  where languages.code = language_code
    and (select count(distinct safety_contacts.kind) from public.safety_contacts
         where safety_contacts.country_code = country
           and safety_contacts.kind in ('emergency', 'child_helpline', 'csam_hotline')) < 3;
$$;
comment on function public.language_countries_without_help(text) is
  'Internal: the countries of a language that lack an emergency number, a child helpline or a hotline (S1-E18-04).';
revoke all on function public.language_countries_without_help(text) from public, anon, authenticated;

/**
 * language_missing_word_lists: which of the two word lists a language lacks.
 * Input: language_code. Returns: 'names' (usernames and pen names), 'comments' (the nudge), both or
 *   an empty list. Errors: none.
 * Where it fits: language_opening_checks() and admin_set_language_status().
 */
create function public.language_missing_word_lists(language_code text)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select array_remove(array[
    case when not exists (select 1 from public.username_word_lists where language = language_code)
      then 'names' end,
    case when not exists (select 1 from public.comment_nudge_words where language = language_code)
      then 'comments' end
  ], null);
$$;
comment on function public.language_missing_word_lists(text) is
  'Internal: which word lists a language lacks, names or comments (S1-E18-04).';
revoke all on function public.language_missing_word_lists(text) from public, anon, authenticated;

/**
 * language_opening_checks: what each interface language still lacks before it can open.
 * Input: nothing. Returns: one row per interface language with the missing word lists, the
 *   countries without help numbers, whether staff checked the report texts and how many tags, genres
 *   and moods have no name. No row for anyone who may not see the settings. Errors: none.
 * Where it fits: Staff › Settings › Markets and languages (LanguagesList).
 */
create function public.language_opening_checks()
returns table (
  code text,
  missing_word_lists text[],
  countries_without_help text[],
  are_report_texts_checked boolean,
  missing_names integer
)
language sql
stable
security definer
set search_path = ''
as $$
  select languages.code,
    public.language_missing_word_lists(languages.code),
    public.language_countries_without_help(languages.code),
    languages.are_report_texts_checked,
    (select count(*)::integer from public.names_missing_in(languages.code) where not is_waiting)
  from public.languages
  where languages.is_interface and public.staff_may('settings', 'view')
  order by languages.code;
$$;
comment on function public.language_opening_checks() is
  'What each interface language still lacks before it can open, for staff who may see the settings (S1-E18-04).';
revoke all on function public.language_opening_checks() from public, anon;
grant execute on function public.language_opening_checks() to authenticated;

/* ---------- 5. Recording the check, and opening ---------- */

/**
 * admin_check_report_texts: records that staff read the report form, the reasons, the decision
 * notice and the appeal in a language, or takes the check back.
 * Input: language_code, is_checked. Returns: the new value.
 * Errors: insufficient_privilege for anyone but the owner and admins; no_data_found for a language
 *   the site can't be read in; check_violation (interface_language) for English and Romanian, and
 *   (language_is_open) when the check is taken back from an open language.
 * Where it fits: Staff › Settings › Markets and languages; logged as settings.language_report_texts.
 */
create function public.admin_check_report_texts(language_code text, is_checked boolean)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.languages;
begin
  perform public.require_settings_staff();
  select * into target from public.languages where code = language_code and is_interface for update;
  if target.id is null then
    raise exception 'The site has no such language.' using errcode = 'no_data_found';
  end if;
  if target.code in ('en', 'ro') then
    raise exception 'Every text is written in this language.'
      using errcode = 'check_violation', hint = 'interface_language';
  end if;
  -- An open language keeps its check: close it first, then take the check back.
  if target.status = 'open' and not coalesce(is_checked, false) then
    raise exception 'Close the language first.'
      using errcode = 'check_violation', hint = 'language_is_open';
  end if;
  update public.languages set are_report_texts_checked = coalesce(is_checked, false)
  where id = target.id;
  perform public.log_staff_action('settings.language_report_texts', 'languages', target.code, null, null,
    jsonb_build_object('checked', target.are_report_texts_checked),
    jsonb_build_object('checked', coalesce(is_checked, false)));
  return coalesce(is_checked, false);
end;
$$;
comment on function public.admin_check_report_texts(text, boolean) is
  'Owner and admins: records that the report texts in a language were checked (S1-E18-04).';
revoke all on function public.admin_check_report_texts(text, boolean) from public, anon;
grant execute on function public.admin_check_report_texts(text, boolean) to authenticated;

/**
 * require_language_safety: stops when an interface language lacks a word list, a help number or the
 * check of its report texts.
 * Input: language_code. Returns: nothing.
 * Errors: check_violation with the hint word_lists_missing, help_numbers_missing or
 *   report_texts_unchecked; the message names what is missing.
 * Where it fits: admin_set_language_status(), just before a language opens.
 */
create function public.require_language_safety(language_code text)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  missing_lists text[] := public.language_missing_word_lists(language_code);
  missing_countries text[] := public.language_countries_without_help(language_code);
begin
  if cardinality(missing_lists) > 0 then
    raise exception 'This language has no word list for: %.', array_to_string(missing_lists, ', ')
      using errcode = 'check_violation', hint = 'word_lists_missing';
  end if;
  if cardinality(missing_countries) > 0 then
    raise exception 'Help numbers are missing for: %.', array_to_string(missing_countries, ', ')
      using errcode = 'check_violation', hint = 'help_numbers_missing';
  end if;
  if not (select languages.are_report_texts_checked from public.languages where code = language_code) then
    raise exception 'Nobody checked the report texts in this language yet.'
      using errcode = 'check_violation', hint = 'report_texts_unchecked';
  end if;
end;
$$;
comment on function public.require_language_safety(text) is
  'Internal: refuses a language without word lists, help numbers or checked report texts (S1-E18-04).';
revoke all on function public.require_language_safety(text) from public, anon, authenticated;

/**
 * admin_set_language_status: opens, readies or closes a language (S1-E11-05, S1-E18-16).
 * S1-E18-04 adds step 4: an interface language opens only with its word lists, the help numbers of
 * the countries where most of its readers live and report texts that staff checked. Inputs and
 * result stay; three more hints: word_lists_missing, help_numbers_missing, report_texts_unchecked.
 */
create or replace function public.admin_set_language_status(language_code text, new_status public.language_status)
returns public.language_status
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.languages;
  moderator_count integer;
  missing_count integer;
begin
  perform public.require_settings_staff();
  select * into target from public.languages where code = language_code for update;
  if target.id is null then
    raise exception 'There is no such language.' using errcode = 'no_data_found';
  end if;
  -- Step 1: Romanian and English stay open: every screen is written in them. MARKETS-2a: the
  -- Nordic interface languages (sv, da, nb) open and close like any other.
  if target.is_interface and target.code in ('ro', 'en') and new_status <> 'open' then
    raise exception 'The interface is in this language, so it stays open.' using errcode = 'check_violation', hint = 'interface_language';
  end if;
  -- Step 2: criterion 2: a language opens only with a moderator who reads it.
  select moderators into moderator_count from public.language_moderator_counts() where code = language_code;
  if new_status <> 'closed' and coalesce(moderator_count, 0) = 0 then
    raise exception 'No moderator who reads this language is on the rota yet.' using errcode = 'check_violation', hint = 'no_moderator';
  end if;
  -- Step 3 (S1-E18-16): an interface language opens only when every approved tag, genre and mood
  -- has a name in it. The count goes with the refusal, so the page can say how many are missing.
  if new_status = 'open' and target.status <> 'open' and target.is_interface then
    select count(*) into missing_count from public.names_missing_in(target.code) where not is_waiting;
    if missing_count > 0 then
      raise exception '% names are missing in this language.', missing_count
        using errcode = 'check_violation', hint = 'names_missing', detail = missing_count::text;
    end if;
    -- Step 4 (S1-E18-04): and only with its word lists, its help numbers and checked report texts.
    perform public.require_language_safety(target.code);
  end if;
  update public.languages set status = new_status where id = target.id;
  perform public.log_staff_action('settings.language_status', 'languages', target.code, null, null,
    jsonb_build_object('status', target.status), jsonb_build_object('status', new_status));
  return new_status;
end;
$$;
