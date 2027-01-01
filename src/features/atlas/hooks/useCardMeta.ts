/**
 * useCardMeta: the short line under a character's name in the family tree and on the card of
 * the relationship map (user stories bundle 6, story 6.7, board E26: "b. 1948 · ex-miner"; S1-E17-39).
 *
 * The line is the year born ("b. 1951") or what the writer wrote there ("13", "1956–1974"), then
 * the occupation, else the character in a line. The tree's ring marks whose tree it is, so the
 * line leaves the role out (board E26).
 * Who uses it: CastCard and FamilyTreeDrawing. What it calls: the Atlas translations.
 */
import type { StoryCharacter } from '../api/characters';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** A year on its own, such as "1951", which reads as "b. 1951". */
const yearOnly = /^\d{4}$/;

/** Joins the facts under a card's name with a middot. */
const factSeparator = ' · ';

/**
 * Gives a function that writes a character's card line.
 *
 * @returns a function from a character to their line, or an empty string when nothing is known
 */
export function useCardMeta() {
  const { t } = useAtlasTranslation();
  return (character: StoryCharacter): string => {
    const facts: string[] = [];
    // Step 1: the year born ("b. 1951"), or the writer's own words for it ("13", "1956–1974").
    const born = (character.sheet.age_or_born ?? '').trim();
    if (born !== '') {
      facts.push(yearOnly.test(born) ? t('connections.map.born', { year: born }) : born);
    }
    // Step 2: their work, else their line.
    const occupation = (character.sheet.occupation ?? '').trim();
    const summary = (character.sheet.summary ?? '').trim();
    if (occupation !== '') {
      facts.push(occupation);
    } else if (summary !== '') {
      facts.push(summary);
    }
    return facts.join(factSeparator);
  };
}
