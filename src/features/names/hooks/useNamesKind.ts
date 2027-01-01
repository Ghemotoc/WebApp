/**
 * NamesKindContext and useNamesKind: whether a page shows first names or last names (S1-E3-34).
 *
 * The two kinds share every component. The page says which kind it is once, and each link, question
 * and word under it follows, so the two can't mix on a page by mistake.
 * Who sets it: NamesRoute, and HelpMePick for its own result. Who reads it: the hooks that ask for
 * names or write an address, and the components with words of their own for last names.
 */
import { createContext, useContext } from 'react';

import type { NamesKind } from '@/lib/characterNames';

/** The kind of the page; first names where nobody says so. */
export const NamesKindContext = createContext<NamesKind>('first');

/**
 * Reads the kind of the page.
 *
 * @returns 'first' or 'last'
 */
export function useNamesKind(): NamesKind {
  return useContext(NamesKindContext);
}
