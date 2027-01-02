/**
 * useRememberLanguage: keeps the language a reader picks for a story, so the story opens in it next
 * time (bundle TRANSLATE-1b; its own file since S1-E20-13, when more than one part of the story
 * page began to offer the languages).
 *
 * Who calls it: ReadInSwitch ("Read in"), AlsoInLine ("Also in") and ClassicEditions ("Editions").
 * What it calls: lib/rememberedEdition.ts for this browser and useRememberedPlace for the account.
 */
import { useRememberedPlace } from '@/lib/remembered/useRememberedPlace';

import type { StoryEdition } from '../api/editions';
import { saveRememberedEdition } from '../lib/rememberedEdition';

/**
 * Keeps the language a reader picks for a story: in this browser (lib/rememberedEdition.ts) and,
 * signed in, in the account so every device opens it (design books item 17).
 *
 * @param editions - the story's editions; the first one's address names the story
 * @returns remember(languageCode)
 */
export function useRememberLanguage(editions: StoryEdition[]): (languageCode: string) => void {
  const firstEditionSlug = editions[0]?.slug ?? null;
  const { remember } = useRememberedPlace('story_edition', firstEditionSlug);
  return (languageCode: string) => {
    if (firstEditionSlug === null) return;
    saveRememberedEdition(firstEditionSlug, languageCode);
    remember({ languageCode });
  };
}
