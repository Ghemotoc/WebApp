/**
 * SearchTitle: a public screen's <title>, built by the shared search title rule (bundle
 * SEO-FIX-4; src/lib/searchTitle.ts): the page's own title, the words for its kind of page that
 * fit, then the site's name, about 50 to 60 characters in all, the same text the server writes
 * into the first HTML.
 * Who shows it: the public screens (Help, guides, landing pages, the chapter reader). What it
 * calls: useSearchTitle. React puts the <title> into the page's <head>.
 */
import type { SearchTitleKind } from '@/lib/searchTitleWords';
import { useSearchTitle } from '@/lib/useSearchTitle';

/** What the title is made of. */
interface SearchTitleProps {
  /** The screen's own title; empty gives the site's name alone. */
  title: string;
  /** The kind of page, for its extra words; leave out for a page with none. */
  kind?: SearchTitleKind;
  /** The page's own extra words, before the kind's (a chapter's writer). */
  extraParts?: readonly string[];
  /**
   * The language of the page's own text; leave out when it is the interface's. The kind's words
   * follow it, so a title is in one language (S1-E11-61).
   */
  language?: string;
}

/**
 * Renders the <title>.
 *
 * @param props - the title, the kind of page, any extra words and the page's language
 * @returns the title element
 */
export function SearchTitle({ title, kind, extraParts = [], language }: SearchTitleProps) {
  return <title>{useSearchTitle(title, kind ?? null, extraParts, language)}</title>;
}
