/**
 * useFooterPageValues: a page's side of footerPageContext (FOOTER-SEO-1). In a file of its own so
 * only the pages that call it download it, never the reader or the first download.
 *
 * Who uses it: the pages that have a placeholder row (StoryListPage, ThreadPage, WriterProfilePage,
 * PublicSeriesPage, PublicPlanPage, HelpPageView, GuidePage, ClassSpaceContent).
 * What it calls: FooterPageContext.
 */
import { useContext, useEffect } from 'react';

import { FooterPageContext } from './footerPageContext';
import type { FooterPageKey } from './footerPageKey';

/**
 * Gives the footer's summary the page's words for as long as the page is on screen.
 *
 * @param values - the placeholders' words, or null while the page's data loads
 * @param key - a row in place of the one the address picks (classSpace on a class space)
 */
export function useFooterPageValues(
  values: Readonly<Record<string, string>> | null,
  key?: FooterPageKey,
): void {
  const setValues = useContext(FooterPageContext);
  // A page builds a new object on every render, so the effect compares the words, not the object;
  // comparing objects would set the state again on every render.
  const signature = values === null && key === undefined ? '' : JSON.stringify([key, values]);
  useEffect(() => {
    if (signature === '') return undefined;
    const [savedKey, savedValues] = JSON.parse(signature) as [
      FooterPageKey | undefined,
      Record<string, string> | null,
    ];
    setValues({ key: savedKey ?? undefined, values: savedValues ?? {} });
    // Leaving the page (or its words changing) takes them away again.
    return () => setValues(null);
  }, [setValues, signature]);
}
