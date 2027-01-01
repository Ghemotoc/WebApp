/**
 * useWebsiteContent: the live website content of one kind for this visitor (stories S1-E11-06,
 * S1-E11-10, S1-E11-12 and S1-E5-08).
 *
 * Who calls it: the public home page, the notice strip and Help.
 * Whose content: on a website page the language in the address ("/ro/help"; a plain address is
 * English, LANG-1); on any other page (the notice strip on Discover, the rules walkthrough) the
 * interface language. The visitor's country only picks a country's own wording where one exists.
 * What it calls: useWebsitePlace, useVisitorCountry (the country from the connection, S1-E2-10) and the
 * WebsiteContentStore's readLive(), then parses each entry with its zod schema from
 * src/schemas/websiteContent.ts and leaves out anything that doesn't fit (a draft can't reach
 * here, but an older shape could). A failed read falls back to the last copy this browser saw
 * (lib/lastKnownContent.ts); the query also keeps its last good answer while it reads again.
 * useLiveContent() does the same for a question of its own, such as one guide by its address (S1-E5-42).
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { useVisitorCountry } from '@/features/safety/hooks/useVisitorCountry';
import { getSupabaseClient, type AppSupabaseClient } from '@/lib/supabase';
import type { WebsiteContentKind } from '@/schemas/websiteContent';

import { appDatabaseReader, type LiveEntry, type Visitor } from '../api/websiteContentStore';
import { recallContent, rememberContent } from '../lib/lastKnownContent';
import { useWebsitePlace } from './useWebsitePlace';

/** How long a read stays fresh: a publish shows within a minute (S1-E11-06 criterion 6). */
const contentFreshMilliseconds = 60 * 1000;

/**
 * How a kind's content is checked: a zod schema, or a plain check of the same form for the notices
 * every page reads (lib/readNotice.ts, S1-E1-29).
 */
export interface ContentCheck<Content> {
  safeParse: (content: unknown) => { success: true; data: Content } | { success: false };
}

/** One live entry with its content parsed. */
export interface ParsedEntry<Content> extends Omit<LiveEntry, 'content'> {
  content: Content;
}

/**
 * Parses each entry, leaving out any whose content doesn't fit the schema.
 *
 * @param entries - the rows as read or recalled
 * @param schema - the kind's schema
 * @returns the entries that fit
 */
function parseEntries<Content>(
  entries: unknown,
  schema: ContentCheck<Content>,
): ParsedEntry<Content>[] {
  if (!Array.isArray(entries)) return [];
  const parsed: ParsedEntry<Content>[] = [];
  for (const entry of entries as LiveEntry[]) {
    const result = schema.safeParse(entry.content);
    if (result.success) parsed.push({ ...entry, content: result.data });
  }
  return parsed;
}

/**
 * Says whose content to read: the language comes from the address on a website page ("/ro/help",
 * English at a plain address, LANG-1) and from the interface everywhere else; the country is
 * always the visitor's, which only picks a country's own wording where one exists.
 *
 * @returns the visitor (the country in upper case, or null when unknown, and the language) and
 *   whether both are known
 */
export function useContentVisitor(): { visitor: Visitor; isKnown: boolean } {
  const { i18n } = useTranslation();
  const place = useWebsitePlace();
  const { countryCode, isKnown } = useVisitorCountry();
  const language = place?.language ?? i18n.resolvedLanguage ?? 'en';
  return { visitor: { country: countryCode, language }, isKnown };
}

/** One question for live website content: its name in the caches and how to ask it. */
export interface LiveQuestion {
  /** The kind ("question"), or another name that says what is asked ("guide:finding-an-idea"). */
  name: string;
  /** Asks the database. */
  read: (client: AppSupabaseClient, visitor: Visitor) => Promise<LiveEntry[]>;
}

/** The saved copy's name: the question, the country and the language. */
function savedCopyKey(name: string, visitor: Visitor): string {
  return `${name}:${visitor.country ?? 'none'}:${visitor.language}`;
}

/**
 * The query behind one question, the same for a page that shows the answer and for a link that
 * asks for it early (S1-E5-42, useGuideAhead).
 *
 * @param question - what to ask
 * @param visitor - the country and the language
 * @returns the query's key, how long it stays fresh and the read
 */
export function liveContentQuery(question: LiveQuestion, visitor: Visitor) {
  return {
    queryKey: ['website-content', question.name, visitor.country, visitor.language],
    staleTime: contentFreshMilliseconds,
    queryFn: async () => {
      // Read, then keep a copy for a day the read fails.
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      const entries = await question.read(client, visitor);
      rememberContent(savedCopyKey(question.name, visitor), entries);
      return entries;
    },
  };
}

/**
 * Reads the live entries one question asks for.
 *
 * @param question - what to ask
 * @param schema - the zod schema of each entry's content
 * @param options.enabled - false waits without reading; true when left out
 * @returns entries (empty while loading), isLoaded and readFailed (true only when even the saved
 *   copy is missing)
 */
export function useLiveContent<Content>(
  question: LiveQuestion,
  schema: ContentCheck<Content>,
  options: { enabled?: boolean } = {},
) {
  const { visitor, isKnown } = useContentVisitor();
  const content = useQuery<LiveEntry[]>({
    ...liveContentQuery(question, visitor),
    enabled: isKnown && options.enabled !== false,
    refetchInterval: contentFreshMilliseconds,
  });
  // The read's answer, or the saved copy when the read failed before any answer came.
  const savedCopy = () => recallContent(savedCopyKey(question.name, visitor));
  const source = content.data ?? (content.isError ? savedCopy() : null);
  const entries = parseEntries(source, schema);
  return {
    entries,
    isLoaded: content.isSuccess || (content.isError && source !== null),
    readFailed: content.isError && source === null,
  };
}

/**
 * Reads the live entries of one kind.
 *
 * @param kind - for example 'question'
 * @param schema - the kind's zod schema
 * @param options.enabled - false waits without reading (the rules walkthrough reads its cards only
 *   for someone who will see them, MUST-1c); true when left out
 * @returns what useLiveContent() returns
 */
export function useWebsiteContent<Content>(
  kind: WebsiteContentKind,
  schema: ContentCheck<Content>,
  options: { enabled?: boolean } = {},
) {
  const question: LiveQuestion = {
    name: kind,
    read: (client, visitor) => appDatabaseReader(client).readLive(kind, visitor),
  };
  return useLiveContent(question, schema, options);
}
