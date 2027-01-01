/**
 * readWords: which words the link to a prompt's stories has: "Read 3 stories", "Read 1 poem" or, when
 * people wrote different things from it, "Read what people wrote" (S1-E11-129; Arthur, 1 Jan 2027).
 *
 * Who calls it: PromptTile. What it calls: nothing.
 */
import { writingKinds, type WritingKind } from '@/lib/promptLibrary';

/** What the link says: a number of one kind, or the words for a mix. */
export type ReadWords = { kind: WritingKind; count: number } | { kind: 'mixed' };

/**
 * Picks the words.
 *
 * @param written - how many stories this reader may see, by kind
 * @returns the words, or null when there is nothing to read yet
 */
export function readWordsOf(written: Record<WritingKind | 'other', number>): ReadWords | null {
  const writtenKinds = writingKinds.filter((kind) => written[kind] > 0);
  const [onlyKind] = writtenKinds;
  // Step 1: nothing but one kind.
  if (onlyKind !== undefined && writtenKinds.length === 1 && written.other === 0) {
    return { kind: onlyKind, count: written[onlyKind] };
  }
  // Step 2: a mix, or only something else such as an essay; or nothing at all.
  return onlyKind !== undefined || written.other > 0 ? { kind: 'mixed' } : null;
}
