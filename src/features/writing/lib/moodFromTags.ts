/**
 * moodFromTags: finds a mood the writer's own tags already name, so the form can offer to tick it
 * (MOODHINT-1; Robert, 17 Dec 2026, proposal 5 of the genres and tags doc: "When a writer types
 * #trist, #heartbreak or #sad, suggest the matching mood").
 *
 * Why: a mood is picked, never typed, so every story uses the same words people search with
 * ("sad poems"). A writer who types #trist as a tag means the mood Sad; ticking it puts the story
 * on the Sad pages and in its search title (MOODS-3, STORYLABELS-1). The tag stays as typed.
 *
 * The words are a fixed list in English and Romanian, compared in the tag's normalised form
 * (lower case, no accents, normaliseTag()), with spaces, hyphens and underscores removed, so
 * "Plot twist", "plot-twist" and "plottwist" all match. No AI and no guessing beyond the list.
 *
 * Who calls it: components/MoodTagHint.tsx. What it calls: lib/tags.ts (normaliseTag).
 */
import { MAXIMUM_STORY_MOODS } from '@/schemas/story';

import { normaliseTag } from './tags';

/**
 * The tag words that mean each mood, in their compared form (no spaces, accents or hyphens).
 * The slugs are the moods table's twelve (MOODS-1). Each list holds the mood's own English and
 * Romanian names plus the words writers commonly tag with.
 */
export const moodTagWords: Readonly<Record<string, readonly string[]>> = {
  feel_good: [
    'feelgood',
    'happy',
    'happiness',
    'joy',
    'uplifting',
    'bunadispozitie',
    'vesel',
    'fericit',
    'fericire',
    'bucurie',
  ],
  sad: [
    'sad',
    'sadness',
    'heartbreak',
    'heartbroken',
    'grief',
    'melancholy',
    'tearjerker',
    'trist',
    'trista',
    'tristete',
    'melancolie',
    'durere',
  ],
  scary: [
    'scary',
    'spooky',
    'creepy',
    'fear',
    'infricosator',
    'infricosatoare',
    'frica',
    'groaza',
    'inspaimantator',
  ],
  raw: ['raw', 'anger', 'angry', 'rage', 'crud', 'cruda', 'furie', 'manie'],
  twisty: [
    'twisty',
    'plottwist',
    'twist',
    'twists',
    'surprise',
    'cuunrasturnaridesituatie',
    'rasturnaredesituatie',
    'surpriza',
  ],
  dark: ['dark', 'grim', 'bleak', 'intunecat', 'intunecata', 'sumbru', 'sumbra'],
  hopeful: ['hopeful', 'hope', 'plindesperanta', 'speranta'],
  cosy: [
    'cosy',
    'cozy',
    'wholesome',
    'comfort',
    'comforting',
    'linistitor',
    'linistitoare',
    'confortabil',
  ],
  funny: [
    'funny',
    'humour',
    'humor',
    'comedy',
    'hilarious',
    'amuzant',
    'amuzanta',
    'haios',
    'haioasa',
    'umor',
    'comedie',
  ],
  romantic: [
    'romantic',
    'romantica',
    'love',
    'lovestory',
    'dragoste',
    'iubire',
    'povestededragoste',
  ],
  tense: ['tense', 'suspense', 'tensionat', 'tensionata', 'tensiune', 'suspans'],
  nostalgic: ['nostalgic', 'nostalgia', 'nostalgica', 'nostalgie'],
};

/**
 * A tag in the form the word lists use: normalised, then without spaces, hyphens, underscores or
 * a leading "#".
 *
 * @param tag - the tag as shown ("Plot twist", "#Trist")
 * @returns the compared form ("plottwist", "trist")
 */
export function comparedTagWord(tag: string): string {
  return normaliseTag(tag)
    .replace(/^#+/, '')
    .replace(/[\s\-_]+/g, '');
}

/**
 * The mood one tag names, if any.
 *
 * @param tag - the tag as shown
 * @returns the mood's slug, or null
 */
export function moodForTag(tag: string): string | null {
  const word = comparedTagWord(tag);
  if (word === '') return null;
  for (const [moodSlug, words] of Object.entries(moodTagWords)) {
    if (words.includes(word)) return moodSlug;
  }
  return null;
}

/** A mood the tags name, with the tag that names it. */
export interface MoodFromTag {
  /** The mood's slug ("sad"). */
  moodSlug: string;
  /** The tag as shown ("trist"). */
  tag: string;
}

/**
 * The first mood the tags name that isn't ticked yet, while there is room for another.
 *
 * @param tags - the story's tags, in the order typed
 * @param moodSlugs - the moods already ticked
 * @param knownMoodSlugs - the moods the list offers (the moods table), so a mood never offered
 *   is never suggested
 * @returns the suggestion, or null when none fits or two moods are ticked
 */
export function suggestedMoodFromTags(
  tags: readonly string[],
  moodSlugs: readonly string[],
  knownMoodSlugs: readonly string[],
): MoodFromTag | null {
  // Step 1: no suggestion once the story has its two moods (MOODS-1).
  if (moodSlugs.length >= MAXIMUM_STORY_MOODS) return null;
  // Step 2: the first tag, in the order typed, that names a mood not ticked yet.
  for (const tag of tags) {
    const moodSlug = moodForTag(tag);
    if (moodSlug === null) continue;
    if (moodSlugs.includes(moodSlug) || !knownMoodSlugs.includes(moodSlug)) continue;
    return { moodSlug, tag };
  }
  return null;
}
