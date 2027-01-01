/**
 * EarlierPrompts: the prompts of the past weeks and the campaigns with their stories, at
 * /prompts/earlier (S1-E11-129). It is the page that stood at /prompts since S1-E11-107.
 *
 * It is downloaded only here, so the library's pages stay light.
 * Who shows it: PromptsRoute, and PromptLibraryPage while the library is empty. What it calls:
 * PromptsPage of the Writers' hub.
 */
import { lazy, Suspense } from 'react';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

const PromptsPage = lazy(async () => ({
  default: (await import('@/features/hub/components/PromptsPage')).PromptsPage,
}));

/**
 * Renders the page, with a wait while it is downloaded.
 *
 * @returns the page
 */
export function EarlierPrompts() {
  return (
    <Suspense fallback={<PagePlaceholder shape="story" />}>
      <PromptsPage />
    </Suspense>
  );
}
