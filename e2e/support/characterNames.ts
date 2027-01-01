/**
 * Names for the browser tests of the names' pages (S1-E3-28). A new database holds no names: the real
 * 94,000 come later, from the workflow "Load names".
 *
 * Who calls it: character-names.spec.ts, character-last-names.spec.ts, use-this-name.spec.ts and
 * names-search.spec.ts. What it calls: runSql, on the local database only.
 */
import { readFileSync } from 'node:fs';

import { runSql } from './database';

/** Takes every name out again, so that the pages are missing, as in a new database. */
export function removeCharacterNames(): void {
  runSql(`
    truncate public.character_names, public.name_languages, public.name_meaning_words cascade;
    select public.refresh_character_names();`);
}

/**
 * Puts a few names in: 24 Swedish ones, which have letter pages, and 20 Japanese ones, which have one
 * list. "Ylva" is the only name with Y and has a meaning; one name is as long as the longest real one.
 */
export function seedCharacterNames(): void {
  removeCharacterNames();
  // Step 1: the two languages as the real file words them, so their phrases are the real ones.
  const languages = readFileSync('content/names/languages.jsonl', 'utf8')
    .split('\n')
    .filter((line) => /"slug": ?"(?:swedish|japanese)"/.test(line))
    .join(',');
  runSql(`
    insert into public.name_languages (slug, label, words, code, site_language, alphabet, own_letters)
    select spoken ->> 'slug', spoken ->> 'label', spoken -> 'words', spoken ->> 'code',
      spoken ->> 'site_language', array(select jsonb_array_elements_text(spoken -> 'alphabet')),
      spoken -> 'own_letters'
    from jsonb_array_elements($names$[${languages}]$names$::jsonb) as spoken;`);
  // Step 2: the names, each in its language.
  runSql(`
    insert into public.character_names (kind, name)
    select 'first', name from unnest(array['Ylva', 'Åsa', 'Öjvind', 'Élisabeth-Alexandrine']) as name
    union all select 'first', 'Sa' || chr(97 + place) from generate_series(0, 19) as place
    union all select 'first', 'さ' || chr(12354 + 2 * place) from generate_series(0, 19) as place;
    insert into public.character_name_languages (name_id, language_slug, kind)
    select id, case when name like 'さ%' then 'japanese' else 'swedish' end, kind
    from public.character_names;`);
  // Step 3: the one meaning, then every list in order.
  runSql(`
    insert into public.name_meaning_words (texts) values ('{"en": "she-wolf", "ro": "lupoaică"}');
    insert into public.character_name_meanings (name_id, word_id)
    select names.id, words.id from public.character_names as names, public.name_meaning_words as words
    where names.name = 'Ylva';
    select public.refresh_character_names();`);
}

/**
 * Gives twelve of the names above a meaning, for the search (S1-E3-35): eleven mean "star", one of
 * them Japanese, and "Öjvind" means "brave", which "curajos" finds in Romanian.
 */
export function seedNameMeanings(): void {
  runSql(`
    insert into public.name_meaning_words (texts, search_words) values
      ('{"en": "star", "ro": "stea"}', '{}'), ('{"en": "brave", "ro": "curaj"}', '{"ro": "curajos"}');
    insert into public.character_name_meanings (name_id, word_id)
    select names.id, words.id from public.character_names as names
    join public.name_meaning_words as words on words.texts ->> 'en' =
      case when names.name = 'Öjvind' then 'brave' when names.name ~ '^Sa[a-j]$|^さあ$' then 'star' end;
    select public.refresh_character_names();`);
}

/**
 * Adds last names to the names above (S1-E3-34): 24 Swedish ones with letter pages, none in Japanese.
 * "Rosenqvist" is the only one with R and the only one with a meaning.
 */
export function seedLastNames(): void {
  runSql(`
    insert into public.character_names (kind, name)
    select 'last', name from unnest(array['Rosenqvist', 'Åberg', 'Öhman', 'Wachtenbergstrandholmen']) as name
    union all select 'last', 'Lind' || chr(97 + place) from generate_series(0, 19) as place;
    insert into public.character_name_languages (name_id, language_slug, kind)
    select id, 'swedish', kind from public.character_names where kind = 'last';
    insert into public.name_meaning_words (texts) values ('{"en": "rose twig", "ro": "crenguță de trandafir"}');
    insert into public.character_name_meanings (name_id, word_id)
    select names.id, words.id from public.character_names as names, public.name_meaning_words as words
    where names.name = 'Rosenqvist' and words.texts ->> 'en' = 'rose twig';
    select public.refresh_character_names();`);
}
