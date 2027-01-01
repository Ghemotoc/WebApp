/**
 * Unit tests for the fields the staff form draws for a guide's blocks (story S1-E11-125).
 */
import { describe, expect, it } from 'vitest';

import {
  guideBlockSchema,
  guideBlockTypes,
  guideChallengeParts,
  guideExampleParts,
  guideTopPictureParts,
} from '@/schemas/guideBlocks';

import {
  challengeParts,
  emptyBlockOf,
  exampleExtraParts,
  guideBlockParts,
  phraseProblemOf,
  topPictureParts,
  withoutEmptyFields,
} from './guideParts';

/** The field names of a list of parts, in alphabetical order. */
const namesOf = (parts: { name: string }[]) => parts.map((part) => part.name).sort();

describe('the fields of the form', () => {
  it.each(guideBlockTypes)('are the fields the website reads for the block "%s"', (type) => {
    const schema = guideBlockSchema.options.find((option) => option.shape.type.value === type);
    const readNames = Object.keys(schema?.shape ?? {}).filter((name) => name !== 'type');
    expect(namesOf(guideBlockParts[type])).toEqual(readNames.sort());
  });

  it('are the fields the website reads for the challenge, the example and the top picture', () => {
    expect(namesOf(challengeParts)).toEqual(Object.keys(guideChallengeParts).sort());
    expect(namesOf(exampleExtraParts)).toEqual(Object.keys(guideExampleParts).sort());
    expect(namesOf(topPictureParts)).toEqual(Object.keys(guideTopPictureParts).sort());
  });

  it.each(guideBlockTypes)('make a new block "%s" the website can read', (type) => {
    expect(guideBlockSchema.safeParse(emptyBlockOf(type)).success).toBe(true);
  });
});

describe('withoutEmptyFields', () => {
  it('leaves out what nobody filled in and keeps the place of every item in a list', () => {
    const block = {
      type: 'scenes',
      question: '',
      cards: [
        { title: '', marks: [] },
        { title: 'After', scene: 'He left.' },
      ],
    };
    expect(withoutEmptyFields(block)).toEqual({
      type: 'scenes',
      cards: [{}, { title: 'After', scene: 'He left.' }],
    });
  });

  it('keeps 0, which puts a block before the text', () => {
    expect(withoutEmptyFields({ afterParagraph: 0 })).toEqual({ afterParagraph: 0 });
  });
});

describe('phraseProblemOf', () => {
  it('accepts a phrase that is in the scene once', () => {
    expect(phraseProblemOf('The door was open.', 'was open')).toBeNull();
  });

  it('names a phrase that is missing, there twice or written with Markdown signs', () => {
    expect(phraseProblemOf('The door was open.', 'The Door')).toBe('phrase_not_found');
    expect(phraseProblemOf('No, no, no.', 'no')).toBe('phrase_twice');
    expect(phraseProblemOf('The *door* was open.', '*door*')).toBe('phrase_signs');
  });
});
