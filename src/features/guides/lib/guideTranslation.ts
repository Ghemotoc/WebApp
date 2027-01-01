/**
 * Lays a guide in another language over the English one (story S1-E11-125): the same steps, blocks,
 * cards and settings as in English, with the words of the translation. A word nobody translated yet is
 * an empty field.
 *
 * Why: a guide in another language is published only with the blocks and every word of the English guide
 * (cms_guide_translation_problems() in the database), so the form never lets the two drift apart.
 * Who calls it: GuideForm, for every language but English.
 */
import type { GuideBlock } from '@/schemas/guideBlocks';
import type { GuideContent, GuideStep } from '@/schemas/guides';

import { isPartValue } from './guideParts';

/** The fields that are the same in every language: they are copied from the English guide. */
const settingNames = new Set([
  'type',
  'afterParagraph',
  'picture',
  'x',
  'y',
  'standsOut',
  'minutes',
  'link',
]);

/**
 * One part of the English guide with the words of the translation.
 *
 * @param english - the part in English: a text, a list, an object or a setting
 * @param own - the same part in the translation, or undefined
 * @returns the translated part, in the shape of the English one
 */
function translatedPart(english: unknown, own: unknown): unknown {
  // Step 1: a text: the translated one, or empty.
  if (typeof english === 'string') return typeof own === 'string' ? own : '';
  // Step 2: a list: item by item.
  if (Array.isArray(english)) {
    const ownItems: unknown[] = Array.isArray(own) ? own : [];
    return english.map((item, index) => translatedPart(item, ownItems[index]));
  }
  // Step 3: an object: field by field; a setting is copied.
  if (isPartValue(english)) {
    const ownFields = isPartValue(own) ? own : {};
    return Object.fromEntries(
      Object.entries(english).map(([name, value]) => [
        name,
        settingNames.has(name) ? value : translatedPart(value, ownFields[name]),
      ]),
    );
  }
  return english;
}

/**
 * The blocks of one step. A block is matched with the translated block of the same type and turn (the
 * second "scenes" with the second "scenes"), so moving a block in English loses no words.
 *
 * @returns the English blocks with the translation's words
 */
function translatedBlocks(english: GuideBlock[], own: GuideBlock[]): GuideBlock[] {
  return english.map((block, index) => {
    const turn = english.slice(0, index).filter((earlier) => earlier.type === block.type).length;
    const match = own.filter((candidate) => candidate.type === block.type)[turn];
    return translatedPart(block, match) as GuideBlock;
  });
}

/**
 * One step: its own heading and text, and the English step's blocks.
 *
 * @returns the step; without the field `blocks` when the English step has none
 */
function translatedStep(english: GuideStep | undefined, own: GuideStep | undefined): GuideStep {
  const { heading = '', body = '', blocks = [] } = own ?? {};
  const englishBlocks = english?.blocks ?? [];
  if (englishBlocks.length === 0) return { heading, body };
  return { heading, body, blocks: translatedBlocks(englishBlocks, blocks) };
}

/**
 * The translation in the shape of the English guide.
 *
 * @param own - the guide in the other language, as its form starts
 * @param english - the English guide it goes live beside, or null while there is none
 * @returns the form values
 */
export function laidOverEnglish(own: GuideContent, english: GuideContent | null): GuideContent {
  if (english === null) return own;
  // Step 1: every English step, and any extra step the translation has.
  const stepCount = Math.max(own.steps.length, english.steps.length);
  const steps = Array.from({ length: stepCount }, (_, index) =>
    translatedStep(english.steps[index], own.steps[index]),
  );
  // Step 2: the exercise, and the example when the English guide has one.
  const tryIt = translatedPart(english.tryIt, own.tryIt) as GuideContent['tryIt'];
  const example =
    english.example === undefined
      ? own.example
      : (translatedPart(english.example, own.example) as GuideContent['example']);
  // Step 3: the picture at the top, with its translated words.
  const { picture, pictureAlt, pictureCaption } = english;
  const words = translatedPart({ pictureAlt, pictureCaption }, own) as Partial<GuideContent>;
  return { ...own, steps, tryIt, example, picture, ...words };
}
