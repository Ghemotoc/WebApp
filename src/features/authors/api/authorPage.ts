/**
 * Reads the page of a classic writer (story S1-E5-17; board A20).
 *
 * Who calls it: hooks/useAuthorPage.ts and hooks/useAuthorPortrait.ts. What it calls next:
 * classic_author_page(), which visitors may ask too. The database decides everything a reader may
 * see: a book hidden in their country or rated above their age neither shows nor counts, and a
 * writer with fewer than three works open to this reader has no page (Robert, 26 Dec 2026).
 */
import {
  toListedStory,
  type ListedStory,
  type ListedStoryRow,
} from '@/features/discovery/api/storyLists';
import type { ClassicAuthorTextsByLanguage } from '@/lib/classicAuthorTexts';
import type { AppSupabaseClient } from '@/lib/supabase';

/** The kinds of work a page sorts by, in the order of its buttons. */
export const workKinds = [
  'novel',
  'short_story',
  'fairy_tale',
  'poem',
  'play',
  'essay',
  'anthem',
] as const;

/** One kind of work. */
export type WorkKind = (typeof workKinds)[number];

/** The licences a portrait may have (classic_authors.portrait_licence). */
export type PortraitLicence = 'public_domain' | 'cc0' | 'cc_by' | 'cc_by_sa';

/** A portrait with the credit its licence asks for. */
export interface AuthorPortrait {
  path: string;
  credit: string | null;
  licence: PortraitLicence;
  sourceUrl: string;
}

/** The page. */
export interface AuthorPageData {
  /** The key of the writer's list of works; the writer is no member, so this is no user ID. */
  id: string;
  slug: string;
  name: string;
  /** Negative before Christ; null when nobody knows it. */
  birthYear: number | null;
  diedYear: number | null;
  /** For "His life"; null gives "Life". */
  pronoun: 'he' | 'she' | 'they' | null;
  /** The texts by language code; empty for a writer without a biography. */
  texts: ClassicAuthorTextsByLanguage;
  sources: { label: string; url: string }[];
  portrait: AuthorPortrait | null;
  /** How many different works; translations count once. */
  worksCount: number;
  /** The kinds of the works besides `best`, with how many of each. */
  kinds: { kind: WorkKind; count: number }[];
  /** The languages the works were written in, the most used first. */
  languages: string[];
  /** The work to start with. */
  best: ListedStory;
}

/** The page's address changed: open this one instead. */
export interface MovedAuthorPage {
  movedTo: string;
}

/** The page as the database answers it. */
interface AuthorPageRow {
  id: string;
  slug: string;
  name: string;
  birth_year: number | null;
  died_year: number | null;
  pronoun: AuthorPageData['pronoun'];
  texts: ClassicAuthorTextsByLanguage;
  source_links: { label: string; url: string }[];
  portrait: {
    path: string;
    credit: string | null;
    licence: PortraitLicence;
    source_url: string;
  } | null;
  works_count: number;
  kinds: { kind: WorkKind; count: number }[];
  languages: { code: string; count: number }[];
  best: ListedStoryRow;
}

/**
 * Turns the database's answer into the page's shape.
 *
 * @param row - the answer
 * @returns the page
 */
function authorPageFrom(row: AuthorPageRow): AuthorPageData {
  const { portrait } = row;
  return {
    id: row.id,
    slug: row.slug,
    name: row.name,
    birthYear: row.birth_year,
    diedYear: row.died_year,
    pronoun: row.pronoun,
    texts: row.texts,
    sources: row.source_links,
    portrait:
      portrait === null
        ? null
        : {
            path: portrait.path,
            credit: portrait.credit,
            licence: portrait.licence,
            sourceUrl: portrait.source_url,
          },
    worksCount: row.works_count,
    kinds: row.kinds,
    languages: row.languages.map((language) => language.code),
    best: toListedStory(row.best),
  };
}

/**
 * Reads the page.
 *
 * @param client - the shared Supabase client
 * @param slug - the writer's address name
 * @returns the page, the address it moved to, or null when this reader finds no page there
 * @throws when the read fails
 */
export async function fetchAuthorPage(
  client: AppSupabaseClient,
  slug: string,
): Promise<AuthorPageData | MovedAuthorPage | null> {
  const { data, error } = await client.rpc('classic_author_page', { author_slug: slug });
  if (error !== null) throw new Error(`Could not read the writer's page: ${error.message}`);
  const answer = data as unknown as AuthorPageRow | { moved_to: string } | null;
  if (answer === null) return null;
  if ('moved_to' in answer) return { movedTo: answer.moved_to };
  return authorPageFrom(answer);
}

/** How long a portrait's address works, in seconds: 30 minutes, as other pictures. */
const portraitAddressSeconds = 1800;

/**
 * Asks Storage for an address of a portrait.
 *
 * @param client - the shared Supabase client
 * @param path - the file in the author-portraits bucket
 * @returns the address, or null when Storage doesn't give one; the page then shows no portrait
 */
export async function fetchPortraitAddress(
  client: AppSupabaseClient,
  path: string,
): Promise<string | null> {
  const { data, error } = await client.storage
    .from('author-portraits')
    .createSignedUrl(path, portraitAddressSeconds);
  return error === null ? data.signedUrl : null;
}
