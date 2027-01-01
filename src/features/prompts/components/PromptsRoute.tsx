/**
 * PromptsRoute: reads an address under /prompts and shows its page (S1-E11-129).
 *
 * One component serves every address, because the last part can be a kind, a topic or a prompt
 * (src/lib/promptLibrary.ts reads it, for the server too).
 * Who calls it: src/app/router.tsx. What it calls: PromptLibraryPage, PromptListPage, OnePromptPage or
 * EarlierPrompts.
 */
import { useLocation } from 'react-router';

import { NotFoundPage } from '@/app/shell/NotFoundPage';
import { parsePromptsPath } from '@/lib/promptLibrary';
import { pathWithoutPlace } from '@/lib/websitePlace';

import { EarlierPrompts } from './EarlierPrompts';
import { OnePromptPage } from './OnePromptPage';
import { PromptLibraryPage } from './PromptLibraryPage';
import { PromptListPage } from './PromptListPage';

/**
 * Renders the page of the address.
 *
 * @returns the page, or "This page isn't here" for an address no page can have
 */
export function PromptsRoute() {
  const { pathname } = useLocation();
  const place = parsePromptsPath(pathWithoutPlace(pathname));
  switch (place?.page) {
    case 'main':
      return <PromptLibraryPage />;
    case 'earlier':
      return <EarlierPrompts />;
    // The key starts a list at its first 24 prompts, and a prompt's buttons afresh.
    case 'list':
      return <PromptListPage key={`${place.kind}/${place.topic ?? ''}`} place={place} />;
    case 'prompt':
      return <OnePromptPage key={place.number} number={place.number} address={place.address} />;
    case undefined:
      return <NotFoundPage />;
  }
}
