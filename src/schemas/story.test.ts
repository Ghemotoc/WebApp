/**
 * The story forms' rules (stories S1-E3-01 and S1-E3-06: the labels).
 */
import { describe, expect, it } from 'vitest';

import { isForEveryone, newStorySchema, ratingChoicesFor, storySettingsSchema } from './story';

const good = {
  storyId: '00000000-0000-4000-9000-000000000099',
  title: 'Stația meteo',
  blurb: 'Bunica notează vremea.',
  languageCode: 'ro',
  categorySlug: 'fiction',
  tags: ['bunici', 'familie'],
  cover: { kind: 'drawn', design: 'waves', background: 'sky', accent: 'violet' },
  rating: 'all_ages',
  isFanFiction: false,
  isParody: false,
  dealsWithAbuseOrCoercion: false,
  ratingReasons: [],
  contentNote: '',
  aiDisclosure: 'no_ai',
  setInCountries: ['RO'],
  genreSlugs: ['cosy_mystery'],
  moodSlugs: ['hopeful'],
  visibility: 'public',
} as const;

/** The issues as [field, message key] pairs. */
function issuesOf(answers: unknown) {
  const result = newStorySchema.safeParse(answers);
  return result.success
    ? []
    : result.error.issues.map((issue) => [issue.path.join('.'), issue.message]);
}

describe('newStorySchema', () => {
  it('asks a new story for a blurb, but lets story settings keep an empty one (NEWLOOK-7a)', () => {
    expect(issuesOf({ ...good, blurb: '  ' })).toEqual([['blurb', 'errors.blurbMissing']]);
    const settingsResult = storySettingsSchema.safeParse({ ...good, blurb: '' });
    const blurbIssues = settingsResult.success
      ? []
      : settingsResult.error.issues.filter((issue) => issue.path[0] === 'blurb');
    expect(blurbIssues).toEqual([]);
  });

  it('accepts a complete story', () => {
    expect(newStorySchema.safeParse(good).success).toBe(true);
    expect(newStorySchema.safeParse({ ...good, cover: { kind: 'automatic' } }).success).toBe(true);
  });

  it('names the field and the message key for each mistake', () => {
    const result = newStorySchema.safeParse({
      ...good,
      title: '   ',
      tags: ['Fantezie', 'fantezie'],
      cover: { kind: 'drawn', design: 'waves', background: 'sky', accent: '#6E93BF' },
    });
    expect(result.success).toBe(false);
    const issues = result.error?.issues.map((issue) => [issue.path.join('.'), issue.message]);
    expect(issues).toContainEqual(['title', 'errors.titleMissing']);
    expect(issues).toContainEqual(['tags', 'errors.duplicateTag']);
    expect(issues?.some(([path]) => path === 'cover.accent')).toBe(true);
  });

  it('refuses an eleventh tag and a title over 200 characters (TITLES-1)', () => {
    const tags = Array.from({ length: 11 }, (_, index) => `tag ${index}`);
    expect(newStorySchema.safeParse({ ...good, tags }).success).toBe(false);
    expect(newStorySchema.safeParse({ ...good, title: 'a'.repeat(201) }).success).toBe(false);
  });

  it('takes a title of exactly 200 characters with spaces (TITLES-1)', () => {
    const title = 'A long title '.repeat(16).slice(0, 199) + 'e';
    expect(title).toHaveLength(200);
    expect(newStorySchema.safeParse({ ...good, title }).success).toBe(true);
  });

  it('asks for a rating and an AI answer before saving (S1-E3-06)', () => {
    const issues = issuesOf({ ...good, rating: null, aiDisclosure: null });
    expect(issues).toContainEqual(['rating', 'errors.ratingRequired']);
    expect(issues).toContainEqual(['aiDisclosure', 'errors.aiRequired']);
  });

  it('a story about abuse or coercion needs 16+ or 18+ and a content note', () => {
    const abuse = { ...good, dealsWithAbuseOrCoercion: true, ratingReasons: ['dark_themes'] };
    expect(issuesOf({ ...abuse, rating: '13_plus' })).toContainEqual([
      'rating',
      'errors.abuseNeedsRating',
    ]);
    expect(issuesOf({ ...abuse, rating: '16_plus' })).toContainEqual([
      'contentNote',
      'errors.abuseNeedsNote',
    ]);
    expect(issuesOf({ ...abuse, rating: '16_plus', contentNote: 'Abuz în familie.' })).toEqual([]);
    expect(issuesOf({ ...abuse, rating: '18_plus', contentNote: 'Abuz în familie.' })).toEqual([]);
  });

  it('a 16+ or 18+ story says why: at least one reason from the list (SPONSORS-f)', () => {
    expect(issuesOf({ ...good, rating: '16_plus' })).toContainEqual([
      'ratingReasons',
      'errors.ratingReasonsMissing',
    ]);
    expect(issuesOf({ ...good, rating: '18_plus', ratingReasons: ['sexual_content'] })).toEqual([]);
    expect(issuesOf({ ...good, rating: '16_plus', ratingReasons: ['romance'] }).length).toBe(1);
  });

  it('asks for no reason below 16+', () => {
    expect(issuesOf({ ...good, rating: '13_plus' })).toEqual([]);
  });

  it('refuses a content note over 300 characters, on both forms', () => {
    const long = { ...good, contentNote: 'a'.repeat(301) };
    expect(issuesOf(long)).toContainEqual(['contentNote', 'errors.contentNoteTooLong']);
    const result = storySettingsSchema.safeParse({
      ...long,
      completionStatus: 'ongoing',
      commentsEnabled: true,
      quoteCardsEnabled: true,
      pictureSharingEnabled: true,
      cardColour: null,
    });
    expect(result.success).toBe(false);
  });
});

describe('storySettingsSchema: pausing new comments (CALM-8)', () => {
  /** A complete settings answer, with the pause asked for. */
  function settingsWith(commentPause: unknown) {
    return storySettingsSchema.safeParse({
      ...good,
      completionStatus: 'ongoing',
      commentsEnabled: true,
      commentAudience: 'everyone',
      commentPause,
      quoteCardsEnabled: true,
      pictureSharingEnabled: true,
      cardColour: null,
      visibility: 'public',
      isAppOnly: false,
      hiddenInCountries: [],
    });
  }

  it('takes 24 hours, 3 days, 7 days, off, or nothing asked', () => {
    for (const choice of ['24h', '3d', '7d', 'off', null]) {
      expect(settingsWith(choice).success).toBe(true);
    }
  });

  it('refuses any other length', () => {
    expect(settingsWith('2w').success).toBe(false);
  });

  it('takes two-letter country codes for where the story is hidden (COUNTRY-1)', () => {
    const answers = {
      ...good,
      completionStatus: 'ongoing',
      commentsEnabled: true,
      commentAudience: 'everyone',
      commentPause: null,
      quoteCardsEnabled: true,
      pictureSharingEnabled: true,
      cardColour: null,
      visibility: 'public',
      isAppOnly: false,
    };
    expect(
      storySettingsSchema.safeParse({ ...answers, hiddenInCountries: ['MD', 'NO'] }).success,
    ).toBe(true);
    expect(
      storySettingsSchema.safeParse({ ...answers, hiddenInCountries: ['Moldova'] }).success,
    ).toBe(false);
  });
});

describe('newStorySchema: where the story is set (CALM-9, board D02)', () => {
  it('takes up to five two-letter country codes', () => {
    expect(issuesOf({ ...good, setInCountries: ['RO', 'MD', 'SE', 'NO', 'DK'] })).toEqual([]);
  });

  it('refuses a sixth country and anything that isn’t a code', () => {
    expect(issuesOf({ ...good, setInCountries: ['RO', 'MD', 'SE', 'NO', 'DK', 'FI'] })).toEqual([
      ['setInCountries', 'errors.setInTooMany'],
    ]);
    expect(issuesOf({ ...good, setInCountries: ['Romania'] })).toEqual([
      ['setInCountries.0', 'errors.setInInvalid'],
    ]);
  });
});

describe('newStorySchema: genres (S1-E3-01)', () => {
  it('takes up to three genre keys', () => {
    expect(issuesOf({ ...good, genreSlugs: ['fantasy', 'romance', 'satire'] })).toEqual([]);
    expect(issuesOf({ ...good, genreSlugs: [] })).toEqual([]);
  });

  it('refuses a fourth genre and anything that isn’t a genre key', () => {
    expect(issuesOf({ ...good, genreSlugs: ['fantasy', 'romance', 'satire', 'horror'] })).toEqual([
      ['genreSlugs', 'errors.genresTooMany'],
    ]);
    expect(issuesOf({ ...good, genreSlugs: ['Epic fantasy'] })).toEqual([
      ['genreSlugs.0', 'errors.genreInvalid'],
    ]);
  });

  it('takes up to two moods and refuses a third (MOODS-1)', () => {
    expect(issuesOf({ ...good, moodSlugs: ['sad', 'hopeful'] })).toEqual([]);
    expect(issuesOf({ ...good, moodSlugs: ['sad', 'hopeful', 'cosy'] })).toEqual([
      ['moodSlugs', 'errors.moodsTooMany'],
    ]);
    expect(issuesOf({ ...good, moodSlugs: ['Not a mood'] })).toEqual([
      ['moodSlugs.0', 'errors.moodInvalid'],
    ]);
  });
});

describe('the three rating choices (S1-E3-15)', () => {
  it('offers Everyone, Young Adult and Adult, and Everyone saves all_ages', () => {
    expect(ratingChoicesFor(null)).toEqual(['all_ages', '16_plus', '18_plus']);
    expect(ratingChoicesFor('18_plus')).toEqual(['all_ages', '16_plus', '18_plus']);
  });

  it('a story saved as 13_plus keeps that value under Everyone until its writer picks again', () => {
    expect(ratingChoicesFor('13_plus')).toEqual(['13_plus', '16_plus', '18_plus']);
  });

  it('counts all_ages and 13_plus as Everyone, and no other rating', () => {
    expect(isForEveryone('all_ages')).toBe(true);
    expect(isForEveryone('13_plus')).toBe(true);
    expect(isForEveryone('16_plus')).toBe(false);
    expect(isForEveryone('18_plus')).toBe(false);
  });
});
