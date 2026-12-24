/**
 * writerLine: the line under a writer's name in the Read page's writer boxes (NEWLOOK-4, board
 * A04 of the website new look): the writer's own headline (profile, C04), or "Writes fiction"
 * from their main category when they wrote none.
 *
 * Who calls it: components/ReadWritersToFollow.tsx and components/RisingWritersCards.tsx. What it
 * calls: nothing; the words are in discovery.json ("risingWriters.writes") and writing.json.
 */
import type { RisingWriter } from '../api/risingWriters';
import { wordsInSentence } from '@/lib/wordInSentence';
import type { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/** The discovery namespace's translate function. */
type Translate = ReturnType<typeof useDiscoveryTranslation>['t'];

/**
 * The line under a writer's name: their own headline, or the category they write in.
 *
 * @param writer - the writer
 * @param t - the discovery namespace's translate function
 * @param language - the interface language, for the lower-case category inside the sentence
 * @returns the words, or null when there is neither
 */
export function writerLine(writer: RisingWriter, t: Translate, language: string): string | null {
  // Step 1: the writer's own words win (profile headline, C04).
  if (writer.headline !== null && writer.headline !== '') return writer.headline;
  // Step 2: otherwise the main category, "Writes fiction".
  if (writer.categorySlug === null) return null;
  const category = t(`categories.${writer.categorySlug}`, { ns: 'writing' });
  return t('risingWriters.writes', { category: wordsInSentence(category, language) });
}
