/**
 * Runs the shared rule cases in contracts/rule-cases/ against the website's own rules (APPS-2d).
 * The Kotlin ports in apps/kotlin/shared/core (package tech.ghemotoc.core.rules) run the same
 * cases in RuleCasesTest.kt, so a phone and the website agree on age rules, dates of birth,
 * chapter blocks, chapter pictures, cover titles, contact details in a text, which way a
 * language runs, the paragraphs of a translation, how short a username can be and the lines of a
 * song, an audio drama and a film script. A downloaded classic is checked in
 * src/features/classic-download/lib/bookFileCases.test.ts. How a chapter's
 * text looks is checked in src/features/reading/lib/readingLookCases.test.ts: that rule reads
 * files through "@/", which the scripts can't. A case that fails here means the website's rule changed:
 * change the case file, run npm run apps:rules and port the change to Kotlin.
 */
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { ageRuleOutcome, joiningAge, ruleFor, type AgeRule } from '../../src/lib/age-rules';
import {
  ageOnDay,
  birthDateOutcome,
  isoDay,
  readBirthDate,
  type CalendarDay,
} from '../../src/lib/birthDate';
import { blockNumberAt, chapterBlocks, parseSpot, spotFor } from '../../src/lib/chapter-blocks';
import { bracketNameOf } from '../../src/lib/chapter-bracket-names';
import { pictureIdFromAddress } from '../../src/lib/chapter-pictures';
import { scriptKindOf } from '../../src/lib/chapter-script-blocks';
import { soundKindOf } from '../../src/lib/layout-words';
import {
  composeTranslation,
  splitParagraphs,
  translatedCount,
  translationFields,
} from '../../src/features/story-languages/lib/paragraphs';
import { findPersonalDetails } from '../../src/features/privacy/lib/personalDetails';
import {
  coverTitleFit,
  coverWriterFit,
  type CoverTitleFontKey,
  type CoverTitleLook,
} from '../../src/lib/cover-title';
import { firstLetterOf } from '../../src/lib/first-letter';
import { shortestHandle } from '../../src/lib/shortestHandle';
import { keptApart, textDirectionFromLetters, textDirectionOf } from '../../src/lib/text-direction';

/** Reads one case file. */
function cases<Shape>(name: string): Shape {
  return JSON.parse(readFileSync(`contracts/rule-cases/${name}.json`, 'utf8')) as Shape;
}

/** Reads "2012-03-14" as a calendar day. */
function day(iso: string): CalendarDay {
  const [year, month, dayOfMonth] = iso.split('-').map(Number);
  return { year: year ?? 0, month: month ?? 0, day: dayOfMonth ?? 0 };
}

type RuleRow = Pick<
  AgeRule,
  'id' | 'countryCode' | 'regionCode' | 'minimumAge' | 'parentalConsentBelow' | 'signupBlockedBelow'
>;
type AgeCases = {
  rules: RuleRow[];
  ruleFor: { country: string | null; region: string; expected: string | null }[];
  outcome: { country: string; age: number | null; expected: string }[];
  joiningAge: { country: string; expected: number }[];
};

describe('the shared age rule cases', () => {
  const file = cases<AgeCases>('age-rules');
  // The fields the rules don't read are filled in plainly.
  const rules: AgeRule[] = file.rules.map((row) => ({
    ...row,
    name: row.countryCode,
    regionName: row.regionCode,
    legalBasis: '',
    source: '',
    dateChecked: '2026-11-06',
    confidence: 'high',
    status: 'to_verify',
    notes: '',
  }));

  it.each(file.ruleFor)('picks the rule for $country $region', (testCase) => {
    expect(ruleFor(rules, testCase.country, testCase.region)?.id ?? null).toBe(testCase.expected);
  });

  it.each(file.outcome)('says $expected at $age in $country', (testCase) => {
    expect(ageRuleOutcome(ruleFor(rules, testCase.country), testCase.age)).toBe(testCase.expected);
  });

  it.each(file.joiningAge)('gives $expected as the joining age in $country', (testCase) => {
    const rule = ruleFor(rules, testCase.country);
    expect(rule === undefined ? null : joiningAge(rule)).toBe(testCase.expected);
  });
});

type BirthCases = {
  read: { day: string; month: string; year: string; today: string; expected: string | null }[];
  age: { birth: string; today: string; expected: number }[];
  outcome: { birth: string | null; adultsOnly: boolean; today: string; expected: string }[];
};

describe('the shared date of birth cases', () => {
  const file = cases<BirthCases>('birth-date');

  it.each(file.read)('reads "$day" "$month" "$year" as $expected', (testCase) => {
    const read = readBirthDate(testCase.day, testCase.month, testCase.year, day(testCase.today));
    expect(read === null ? null : isoDay(read)).toBe(testCase.expected);
  });

  it.each(file.age)('counts $expected years from $birth to $today', (testCase) => {
    expect(ageOnDay(day(testCase.birth), day(testCase.today))).toBe(testCase.expected);
  });

  it.each(file.outcome)('says $expected for $birth', (testCase) => {
    const birth = testCase.birth === null ? null : day(testCase.birth);
    expect(birthDateOutcome(birth, testCase.adultsOnly, day(testCase.today))).toBe(
      testCase.expected,
    );
  });
});

type BlockCases = {
  blocks: { markdown: string; expected: { number: number; start: number; text: string }[] }[];
  blockAt: { markdown: string; offset: number; expected: number }[];
  parseSpot: { spot: string | null; expected: { first: number; last: number } | null }[];
  spotFor: { first: number; last: number; expected: string }[];
};

describe('the shared chapter block cases', () => {
  const file = cases<BlockCases>('chapter-blocks');

  it.each(file.blocks)('cuts $markdown into its blocks', (testCase) => {
    expect(chapterBlocks(testCase.markdown)).toEqual(testCase.expected);
  });

  it.each(file.blockAt)('finds block $expected at $offset', (testCase) => {
    expect(blockNumberAt(chapterBlocks(testCase.markdown), testCase.offset)).toBe(
      testCase.expected,
    );
  });

  it.each(file.parseSpot)('reads the spot $spot', (testCase) => {
    expect(parseSpot(testCase.spot ?? undefined)).toEqual(testCase.expected);
  });

  it.each(file.spotFor)('writes $expected', (testCase) => {
    expect(spotFor({ first: testCase.first, last: testCase.last })).toBe(testCase.expected);
  });
});

type PictureCases = { pictureId: { address: string | null; expected: string | null }[] };

describe('the shared chapter picture cases', () => {
  const file = cases<PictureCases>('chapter-pictures');

  it.each(file.pictureId)('reads $expected from $address', (testCase) => {
    expect(pictureIdFromAddress(testCase.address)).toBe(testCase.expected);
  });
});

type CoverCases = {
  titleFit: {
    title: string;
    look: CoverTitleLook;
    font: CoverTitleFontKey;
    /** How tall the writer's line is under the title, in cqi; left out for none (S1-E3-21). */
    writerHeight?: number;
    expected: number;
  }[];
  writerFit: { name: string; look: CoverTitleLook; expected: number }[];
};

describe('the shared cover title cases', () => {
  const file = cases<CoverCases>('cover-title');

  it.each(file.titleFit)('fits "$title" on a $look cover in $font at $expected', (testCase) => {
    const { title, look, font, writerHeight, expected } = testCase;
    expect(coverTitleFit(title, look, font, writerHeight)).toBe(expected);
  });

  it.each(file.writerFit)('fits "$name" on a $look cover at $expected', (testCase) => {
    expect(coverWriterFit(testCase.name, testCase.look)).toBe(testCase.expected);
  });
});

type PersonalDetailCases = {
  found: { text: string; expected: string[] }[];
  leftAlone: { text: string }[];
};

describe('shared contact detail cases', () => {
  const file = cases<PersonalDetailCases>('personal-details');

  it.each(file.found)('finds $expected in "$text"', ({ text, expected }) => {
    expect(findPersonalDetails(text)).toEqual(expected);
  });

  it.each(file.leftAlone)('leaves "$text" alone', ({ text }) => {
    expect(findPersonalDetails(text)).toEqual([]);
  });
});

describe('the shared cases of which way a language runs', () => {
  const file = cases<{
    rightToLeft: string[];
    leftToRight: string[];
    wordsFromTheRight: string[];
    wordsFromTheLeft: string[];
    keptApart: { words: string; expected: string }[];
  }>('text-direction');

  it.each(file.rightToLeft)('runs "%s" from right to left', (languageTag) => {
    expect(textDirectionOf(languageTag)).toBe('rtl');
  });

  it.each(file.leftToRight)('runs "%s" from left to right', (languageTag) => {
    expect(textDirectionOf(languageTag)).toBe('ltr');
  });

  it.each(file.wordsFromTheRight)('starts the words "%s" at the right', (words) => {
    expect(textDirectionFromLetters(words)).toBe('rtl');
  });

  it.each(file.wordsFromTheLeft)('starts the words "%s" at the left', (words) => {
    expect(textDirectionFromLetters(words)).toBe('ltr');
  });

  it.each(file.keptApart)('keeps "$words" apart only when it must', ({ words, expected }) => {
    expect(keptApart(words)).toBe(expected);
  });
});

describe('the shared cases of the first letter of a name', () => {
  const file = cases<{ cases: { text: string; letter: string; why: string }[] }>('first-letter');

  it.each(file.cases)('starts "$text" with "$letter" ($why)', ({ text, letter }) => {
    expect(firstLetterOf(text)).toBe(letter);
  });
});

type TranslationCases = {
  split: { body: string; expected: string[] }[];
  fields: { originals: string[]; draft: string; expected: string[] }[];
  compose: { originals: string[]; fields: string[]; expected: string }[];
  count: { fields: string[]; expected: number }[];
};

describe('the shared cases of a translation beside its original', () => {
  const file = cases<TranslationCases>('translation-paragraphs');

  it.each(file.split)('cuts "$body" into paragraphs', ({ body, expected }) => {
    expect(splitParagraphs(body)).toEqual(expected);
  });

  it.each(file.fields)('opens "$draft" beside $originals', ({ originals, draft, expected }) => {
    expect(translationFields(originals, draft)).toEqual(expected);
  });

  it.each(file.compose)('saves $fields beside $originals', ({ originals, fields, expected }) => {
    expect(composeTranslation(originals, fields)).toBe(expected);
  });

  it.each(file.count)('counts $expected in $fields', ({ fields, expected }) => {
    expect(translatedCount(fields)).toBe(expected);
  });
});

type UsernameCases = { shortest: { name: string; expected: number }[] };

describe('the shared username length cases', () => {
  const file = cases<UsernameCases>('username-length');

  it.each(file.shortest)('asks at least $expected characters of "$name"', (testCase) => {
    expect(shortestHandle(testCase.name)).toBe(testCase.expected);
  });
});

type LineCases = {
  bracketName: { text: string; expected: string | null }[];
  soundKind: { word: string; expected: string | null }[];
  scriptKind: {
    headingLevel: number;
    isQuoted: boolean;
    isAllBold: boolean;
    words: string;
    expected: string;
  }[];
};

describe('the shared cases for the lines of songs, audio dramas and film scripts', () => {
  const file = cases<LineCases>('chapter-lines');

  it.each(file.bracketName)('reads the name $expected in "$text"', (testCase) => {
    expect(bracketNameOf(testCase.text)).toBe(testCase.expected);
  });

  it.each(file.soundKind)('knows "$word" as $expected', (testCase) => {
    expect(soundKindOf(testCase.word)).toBe(testCase.expected);
  });

  it.each(file.scriptKind)('calls "$words" a line of $expected', ({ expected, ...shape }) => {
    expect(scriptKindOf(shape)).toBe(expected);
  });
});
