/**
 * Runs the shared cases of how a chapter's text looks (contracts/rule-cases/reading-look.json,
 * APPS-RS-1) against the website's own rules. The Kotlin port runs the same cases in
 * RuleCasesTest.kt, so a phone and the website draw the same text. The other shared rules are
 * checked in scripts/contracts/rule-cases.test.ts, which also says what to do when a case fails.
 */
import { describe, expect, it } from 'vitest';
import readingLook from '../../../../contracts/rule-cases/reading-look.json';
import {
  defaultReadingSettings,
  type ReadingLineSpacing,
  type ReadingLineWidth,
} from '../api/readingSettings';
import { isInsideNightHours, minutesOf } from './nightByClock';
import {
  clampTextSize,
  deviceTextSize,
  readingColumnWidth,
  readingTextStyle,
} from './readingStyle';

type ReadingLookCases = {
  minutesOf: { time: string; expected: number | null }[];
  nightHours: { now: number; from: string | null; until: string | null; expected: boolean }[];
  clampTextSize: { size: number; expected: number }[];
  deviceTextSize: { rootFontSize: number; windowWidth: number; expected: number }[];
  lineWidth: { width: ReadingLineWidth; expected: number }[];
  lineHeight: { spacing: ReadingLineSpacing; expected: number }[];
};

describe('the shared reading look cases', () => {
  const file = readingLook as ReadingLookCases;

  it.each(file.minutesOf)('reads "$time" as $expected minutes', (testCase) => {
    expect(minutesOf(testCase.time)).toBe(testCase.expected);
  });

  it.each(file.nightHours)('at minute $now, $from to $until is night: $expected', (testCase) => {
    // The website reads a Date; the hours and minutes are the device's own.
    const now = new Date(2026, 11, 23, Math.floor(testCase.now / 60), testCase.now % 60);
    expect(isInsideNightHours(now, testCase.from, testCase.until)).toBe(testCase.expected);
  });

  it.each(file.clampTextSize)('keeps $size as $expected', (testCase) => {
    expect(clampTextSize(testCase.size)).toBe(testCase.expected);
  });

  it.each(file.deviceTextSize)(
    'follows a root size of $rootFontSize at $windowWidth wide with $expected',
    (testCase) => {
      expect(deviceTextSize(testCase.rootFontSize, testCase.windowWidth)).toBe(testCase.expected);
    },
  );

  it.each(file.lineWidth)('draws a $width column $expected wide', (testCase) => {
    expect(readingColumnWidth(testCase.width)).toBe(testCase.expected);
  });

  it.each(file.lineHeight)('sets $spacing lines $expected apart', (testCase) => {
    const settings = { ...defaultReadingSettings, lineSpacing: testCase.spacing };
    expect(readingTextStyle(settings, 20).lineHeight).toBe(testCase.expected);
  });
});
