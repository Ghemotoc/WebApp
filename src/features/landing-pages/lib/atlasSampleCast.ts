/**
 * atlasSampleCast: the Atlas map block's people and ties in the shape Story Atlas reads from the
 * database (S1-E11-93), so its own map draws them. The line formats are in atlasSample.ts.
 * Who calls it: AtlasMapSample. What it calls: atlasSample and planLines.
 */
import type { StoryCast } from '@/features/atlas/api/characters';

import { parseAtlasPeople, partsOf, type AtlasPerson } from './atlasSample';
import { planLines } from './planBlocks';

/** The kinds a line may name, the same list as relationshipKinds in Story Atlas. */
type TieKind = StoryCast['relationships'][number]['kind'];
const tieKinds: readonly TieKind[] = [
  'parent_of',
  'sibling_of',
  'partner_of',
  'cousin_of',
  'loves',
  'made',
  'friend_of',
  'ally_of',
  'mentors',
  'works_for',
  'enemy_of',
  'resents',
  'killed',
  'custom',
];

/**
 * Reads the ties between the people. A tie with an unknown kind, or with someone who isn't in the
 * list, is left out, so the map never draws a line to nowhere.
 *
 * @param words - the field's words
 * @param people - the people already read
 * @returns the relationships, by the people's places in the list
 */
function parseTies(words: string, people: readonly AtlasPerson[]): StoryCast['relationships'] {
  const placeOf = (name: string) => people.findIndex((person) => person.name === name);
  return planLines(words).flatMap((line, place) => {
    const [from = '', kindName = '', to = '', ownWords = ''] = partsOf(line);
    const kind = tieKinds.find((known) => known === kindName);
    const fromPlace = placeOf(from);
    const toPlace = placeOf(to);
    if (kind === undefined || fromPlace === -1 || toPlace === -1) return [];
    return [
      {
        id: `tie-${String(place)}`,
        fromId: `person-${String(fromPlace)}`,
        toId: `person-${String(toPlace)}`,
        kind,
        customLabel: ownWords,
        reverseLabel: '',
        cousinDegree: kind === 'cousin_of' ? 1 : null,
        cousinRemoved: kind === 'cousin_of' ? 0 : null,
        note: '',
        fromSeries: false,
      },
    ];
  });
}

/**
 * Builds the sample story's cast.
 *
 * @param peopleWords - the "people" field
 * @param tieWords - the "ties" field
 * @returns the cast, with no pictures, chapters or colours of its own
 */
export function atlasSampleCast(peopleWords: string, tieWords: string): StoryCast {
  const people = parseAtlasPeople(peopleWords);
  return {
    storyId: 'sample',
    storySlug: 'sample',
    storyTitle: '',
    series: null,
    characters: people.map((person, place) => ({
      id: `person-${String(place)}`,
      name: person.name,
      role: person.isProtagonist ? 'protagonist' : 'supporting',
      gender: null,
      sheet: { occupation: person.words },
      customValues: {},
      firstAppearance: null,
      picture: null,
      pictureAlt: '',
      fromSeries: false,
      sharedWith: 0,
    })),
    fields: [],
    chapters: [],
    relationships: parseTies(tieWords, people),
    relationshipColours: {},
  };
}
