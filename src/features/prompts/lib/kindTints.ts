/**
 * kindTints: the color of the box for each kind of writing, the same on the main page and on the
 * kind's and its topics' own pages (S1-E11-129; the drawings Robert approved on 31 Dec 2026).
 *
 * Who uses it: KindBand and PromptListPage. What it calls: nothing.
 */
import type { WritingKind } from '@/lib/promptLibrary';

/** Pink for stories, green for poems, sky blue for plays. */
export const kindTints: Readonly<Record<WritingKind, string>> = {
  story: 'bg-card-pink',
  poem: 'bg-card-green',
  play: 'bg-card-sky',
};
