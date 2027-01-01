/**
 * Runs the shared recipe cases (contracts/rule-cases/recipe-amounts.json, S1-E16-26) against the
 * website's own sums. The Kotlin port runs the same cases in RuleCasesTest.kt, so a recipe shows
 * the same amounts on a phone and on the website. scripts/contracts/rule-cases.test.ts says what
 * to do when a case fails.
 */
import { describe, expect, it } from 'vitest';
import cases from '../../../../contracts/rule-cases/recipe-amounts.json';
import { parseMinutes } from '@/features/writing/lib/recipeDraft';
import {
  clampServings,
  formatQuantity,
  parseQuantity,
  scaleQuantity,
  timeParts,
} from '@/lib/recipe-amounts';
import { ingredientAmountText } from './recipeReading';

describe('the shared recipe amount cases', () => {
  it.each(cases.scale)('takes $quantity from $recipeServes to $chosenServes', (testCase) => {
    const { quantity, recipeServes, chosenServes, expected } = testCase;
    expect(scaleQuantity(quantity ?? undefined, recipeServes, chosenServes) ?? null).toBe(expected);
  });

  it.each(cases.format)('writes $quantity in $language as $expected', (testCase) => {
    expect(formatQuantity(testCase.quantity, testCase.language)).toBe(testCase.expected);
  });

  it.each(cases.largerUnit)('writes $quantity $unit in $expectedUnit', (testCase) => {
    // The same servings on both sides, so only the unit changes.
    const words = {
      recipeServes: 1,
      chosenServes: 1,
      locale: 'en',
      unitWord: (unit: string) => unit,
    };
    const expected = `${formatQuantity(testCase.expectedQuantity, 'en')} ${testCase.expectedUnit}`;
    expect(ingredientAmountText({ quantity: testCase.quantity, unit: testCase.unit }, words)).toBe(
      expected,
    );
  });

  it.each(cases.clampServings)('keeps $value servings at $expected', (testCase) => {
    expect(clampServings(testCase.value)).toBe(testCase.expected);
  });

  it.each(cases.timeParts)('splits $minutes minutes', (testCase) => {
    const { days, hours, rest } = testCase;
    expect(timeParts(testCase.minutes)).toEqual({ days, hours, minutes: rest });
  });

  it.each(cases.parseQuantity)('reads the amount "$typed" as $expected', (testCase) => {
    expect(parseQuantity(testCase.typed) ?? null).toBe(testCase.expected);
  });

  it.each(cases.parseMinutes)('reads the time "$typed" as $expected', (testCase) => {
    expect(parseMinutes(testCase.typed) ?? null).toBe(testCase.expected);
  });
});
