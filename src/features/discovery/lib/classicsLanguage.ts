/**
 * The Classics page's language chips (NEWLOOK-4e; board A18 "Language of the classics"):
 * Romanian, English and World, translated, and which list filter each one means.
 *
 * Who calls it: components/ClassicsPage.tsx (the chosen chip, kept in ?language= so a shared
 * address opens on the same shelves), ClassicsShelves.tsx (the filter) and server/start-data.ts, which
 * sends the shelves of the first chip along with the page. The server can't read "@/" paths, so this
 * file has none. What it calls next: nothing; the filter goes to browse_stories() through the usual list request.
 */
import { everyLanguage } from '../../../lib/storyListQuestion';

/** The three chips, in the board's order. */
export const classicsLanguageChoices = ['ro', 'en', 'world'] as const;

/** One chip. */
export type ClassicsLanguageChoice = (typeof classicsLanguageChoices)[number];

/**
 * Reads the chip from the address, or picks one from the interface language when the address
 * names none (or names something else): Romanian for a Romanian interface, English otherwise.
 *
 * @param value - ?language= from the address, or null
 * @param interfaceLanguage - the interface language ('ro', 'en', …)
 * @returns the chip to show pressed
 */
export function classicsLanguageFrom(
  value: string | null,
  interfaceLanguage: string,
): ClassicsLanguageChoice {
  // Step 1: a chip the address names wins, so a shared link opens on the same shelves.
  const named = classicsLanguageChoices.find((choice) => choice === value);
  if (named !== undefined) return named;
  // Step 2: otherwise the interface language's own classics first.
  return interfaceLanguage.startsWith('ro') ? 'ro' : 'en';
}

/**
 * The language filter a chip means for the shelves. World lists every language until the
 * database can pick translated classics alone (docs/board-fixes.md, "A18 World, translated").
 *
 * @param choice - the chip
 * @returns a language code for browse_stories(), or everyLanguage for no filter
 */
export function classicsLanguageCode(choice: ClassicsLanguageChoice): string {
  return choice === 'world' ? everyLanguage : choice;
}
