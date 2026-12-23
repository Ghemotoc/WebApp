/**
 * footerPageContext: lets a page give the footer's page summary its own words, such as a list's
 * name or a thread's title, and, where the address can't tell, the row to use (a class space's
 * page asks for classSpace) (FOOTER-SEO-1; the SEO doc "SEO: footer page summaries for every
 * page": placeholders come from the page's data).
 *
 * Who uses it: AppLayout (holds the values and passes them to FooterPageSummary) and
 * useFooterPageValues (the pages' side, in its own file so it stays out of the first download).
 * What it calls: React context only.
 */
import { createContext } from 'react';

import type { FooterPageKey } from './footerPageKey';

/** What a page gives the footer. */
export interface FooterPageValues {
  /** A row in place of the one the address picks; left out to keep the address's row. */
  key?: FooterPageKey;
  /** The page's own words for the row's placeholders ("listName", "threadTitle"…). */
  values: Readonly<Record<string, string>>;
}

/** Tells the shell which values the footer's summary uses, or null for none. */
export const FooterPageContext = createContext<(values: FooterPageValues | null) => void>(
  () => undefined,
);

/**
 * The page the visitor arrived on and the description the server wrote into its first HTML, read
 * once when the app starts (FOOTER-SEO-1 part 2). The footer's summary is the description of
 * every page the server gave none (src/app/shell/pageDescription.ts), and the server's own words
 * stay on the page they were written for. Kept here, in the first download, because the lazy
 * summary may load after the first move to another page.
 */
export const arrivalPage = {
  pathname: typeof window === 'undefined' ? '' : window.location.pathname,
  description:
    typeof document === 'undefined'
      ? null
      : (document.head.querySelector('meta[name="description"]')?.getAttribute('content') ?? null),
};
