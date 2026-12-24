/**
 * Staff: the names of tags, genres and moods that a language still lacks, and saving a list of
 * them in one go (story S1-E18-16).
 *
 * Who calls it: hooks/useNamesToWrite.ts (Staff › Tags › Languages).
 * What it calls next: the languages table (anyone may read it), admin_names_to_write() and
 * admin_save_names() (supabase/migrations/20270205101419_s1_e18_16_names_in_every_language.sql).
 * Both functions check the tag staff again, and the save writes one line to the audit log.
 */
import { websiteErrorFrom } from '@/features/website/api/websiteContentStore';
import type { AppSupabaseClient } from '@/lib/supabase';

/** The most names admin_save_names() takes at once. */
const namesPerCall = 500;

/** One interface language staff write names in. */
export interface NamesLanguage {
  code: string;
  isOpen: boolean;
}

/** One tag, genre or mood without a name in the chosen language. */
export interface NameToWrite {
  /** 'genre', 'mood' or 'tag'. */
  kind: string;
  /** The genre's or mood's slug, or the tag's ID. */
  key: string;
  english: string;
  romanian: string;
  /** True for a tag staff haven't approved or rejected yet. */
  isWaiting: boolean;
}

/** One name staff typed or loaded. */
export interface WrittenName {
  kind: string;
  key: string;
  name: string;
}

/** One name the database refused, and why. */
export interface RefusedName extends WrittenName {
  /** 'unknown', 'too_long', 'taken', 'fixed' or 'empty'. */
  problem: string;
  /** The English name of the tag that has this name already, when the problem is 'taken'. */
  takenBy: string | null;
}

/** What a save did. */
export interface SavedNames {
  saved: number;
  refused: RefusedName[];
}

/**
 * The languages of the interface, open or closed, in the order of their codes.
 *
 * @param client - the shared client
 * @returns the languages
 * Errors: a WebsiteContentError when the database can't be read.
 */
export async function fetchNamesLanguages(client: AppSupabaseClient): Promise<NamesLanguage[]> {
  const { data, error } = await client
    .from('languages')
    .select('code, status')
    .eq('is_interface', true)
    .order('code');
  if (error !== null) throw websiteErrorFrom(error);
  return data.map((row) => ({ code: row.code, isOpen: row.status === 'open' }));
}

/**
 * What a language still lacks.
 *
 * @param client - the shared client
 * @param languageCode - an interface language
 * @returns genres, then moods, then tags, by English name
 * Errors: a WebsiteContentError ("not_allowed" for staff outside moderation).
 */
export async function fetchNamesToWrite(
  client: AppSupabaseClient,
  languageCode: string,
): Promise<NameToWrite[]> {
  const { data, error } = await client.rpc('admin_names_to_write', {
    wanted_language: languageCode,
  });
  if (error !== null) throw websiteErrorFrom(error);
  return data.map((row) => ({
    kind: row.kind,
    key: row.key,
    english: row.english,
    romanian: row.romanian,
    isWaiting: row.is_waiting,
  }));
}

/** admin_save_names()'s answer as it arrives. */
interface SavedNamesAnswer {
  saved: number;
  refused: {
    kind: string | null;
    key: string | null;
    name: string | null;
    problem: string;
    taken_by: string | null;
  }[];
}

/**
 * Saves names in a language. The good ones stay saved when others are refused.
 *
 * @param client - the shared client
 * @param languageCode - an interface language
 * @param names - the names; a long list goes in parts of 500
 * @returns how many are saved, and the refused ones with the reason
 * Errors: a WebsiteContentError.
 */
export async function saveNames(
  client: AppSupabaseClient,
  languageCode: string,
  names: WrittenName[],
): Promise<SavedNames> {
  const result: SavedNames = { saved: 0, refused: [] };
  for (let start = 0; start < names.length; start += namesPerCall) {
    const part = names.slice(start, start + namesPerCall);
    const { data, error } = await client.rpc('admin_save_names', {
      wanted_language: languageCode,
      new_names: part.map(({ kind, key, name }) => ({ kind, key, name })),
    });
    if (error !== null) throw websiteErrorFrom(error);
    const answer = data as unknown as SavedNamesAnswer;
    result.saved += answer.saved;
    result.refused.push(
      ...answer.refused.map((row) => ({
        kind: row.kind ?? '',
        key: row.key ?? '',
        name: row.name ?? '',
        problem: row.problem,
        takenBy: row.taken_by,
      })),
    );
  }
  return result;
}
