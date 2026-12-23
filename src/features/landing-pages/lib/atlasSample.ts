/**
 * atlasSample: reads the Atlas map block's lines (S1-E11-93), so a public page can show the real
 * relationship map with a sample story.
 *   areas   Name | how many it holds                 (the second is the one the page shows open)
 *   people  Name | who they are                      ("| protagonist" at the end for the lead)
 *   ties    Name | kind | Name                       ("| own words" at the end for kind custom)
 * The kinds are Story Atlas's own (relationshipKinds). landing_tool_problems() checks the same
 * formats before publishing. The ties are read in atlasSampleCast.ts, which needs Story Atlas's
 * own types and so stays out of the server.
 * Who calls it: AtlasMapBlock, atlasSampleCast and server/landing-words.ts. What it calls:
 * planLines(), so every block reads lines the same way.
 */
import { planLines } from './planBlocks';

/** One area of the plan, as the Atlas menu names it. */
export interface AtlasArea {
  name: string;
  count: string;
}

/** One person of the sample story. */
export interface AtlasPerson {
  name: string;
  words: string;
  isProtagonist: boolean;
}

/**
 * One line's parts.
 *
 * @param line - the line
 * @returns the parts between the "|"s, trimmed
 */
export function partsOf(line: string): string[] {
  return line.split('|').map((part) => part.trim());
}

/**
 * Reads the areas.
 *
 * @param words - the field's words
 * @returns the areas in order
 */
export function parseAtlasAreas(words: string): AtlasArea[] {
  return planLines(words).map((line) => {
    const [name = '', count = ''] = partsOf(line);
    return { name, count };
  });
}

/**
 * Reads the people. A line without a name is left out.
 *
 * @param words - the field's words
 * @returns the people in order
 */
export function parseAtlasPeople(words: string): AtlasPerson[] {
  return planLines(words)
    .map((line) => {
      const [name = '', about = '', role = ''] = partsOf(line);
      return { name, words: about, isProtagonist: role === 'protagonist' };
    })
    .filter((person) => person.name !== '');
}
