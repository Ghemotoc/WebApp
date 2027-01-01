/**
 * Runs the shared recipes and how-tos of contracts/rule-cases/recipe-writing.json through the
 * website's own rules (S1-E16-44). The Kotlin port runs the same cases in LayoutWritingTest.kt, so
 * a recipe written on a phone is stored as the same text here.
 */
import { describe, expect, it } from 'vitest';

import cases from '../../../../contracts/rule-cases/recipe-writing.json';

import { howToDraftFrom, howToFieldsFrom, howToProblems } from './howToDraft';
import { howToToMarkdown, type HowToTextLabels } from './howToMarkdown';
import {
  recipeDraftFrom,
  recipeFieldsFrom,
  recipeProblems,
  startFromParagraphs,
} from './recipeDraft';
import { recipeToMarkdown, type RecipeTextLabels } from './recipeMarkdown';

/** The words both sides use, the same as in LayoutWritingTest.kt. */
const recipeLabels: RecipeTextLabels = {
  serves: 'Serves',
  prep: 'Prep',
  cook: 'Cook',
  rest: 'Rest',
  ingredients: 'Ingredients',
  steps: 'Steps',
  tips: 'Tips',
  storyBehind: 'The story behind it',
  contains: 'Contains',
  minutes: (minutes) => `${minutes} min`,
  unit: (unit) => (unit === 'to_taste' ? 'to taste' : unit),
  tick: (key) => key,
  locale: 'en',
};

const howToLabels: HowToTextLabels = {
  difficulty: 'Difficulty',
  time: 'Time',
  makes: 'Makes',
  materials: 'Materials',
  tools: 'Tools',
  safetyNotes: 'Safety notes',
  steps: 'Steps',
  storyBehind: 'The story behind it',
  level: (difficulty) => difficulty,
  duration: (minutes) => `${minutes} min`,
  check: (check) => `Check: ${check}`,
  locale: 'en',
};

describe('the shared recipe and how-to writing cases', () => {
  it.each(cases.recipe)('writes $name out', ({ fields, markdown, missing }) => {
    const draft = recipeDraftFrom(fields);
    expect(recipeToMarkdown(recipeFieldsFrom(draft), recipeLabels)).toBe(markdown);
    expect(recipeProblems(draft).missing).toEqual(missing);
  });

  it.each(cases.howTo)('writes $name out', ({ fields, markdown, missing }) => {
    const draft = howToDraftFrom(fields);
    expect(howToToMarkdown(howToFieldsFrom(draft), howToLabels)).toBe(markdown);
    expect(howToProblems(draft).missing).toEqual(missing);
  });

  it.each(cases.fromText)('starts the steps from $name', ({ text, picture, steps }) => {
    const start = startFromParagraphs(text);
    expect(start.picture).toEqual(picture);
    expect(start.steps.map((step) => ({ text: step.text, picture: step.picture }))).toEqual(steps);
  });
});
