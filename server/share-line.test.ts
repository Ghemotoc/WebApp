/**
 * Tests for the line under a shared story's card (server/share-line.ts; NEWLOOK-13b, canvas
 * Version 48): what the link is, then what to do, never more than 140 characters.
 */
import { describe, expect, it } from 'vitest';

import englishSharedLink from '../src/locales/en/sharedLink.json';
import romanianSharedLink from '../src/locales/ro/sharedLink.json';
import { SHARE_LINE_LENGTH, shareLine, type ShareLineFacts } from './share-line.ts';

const english = englishSharedLink.linkPreview;
const romanian = romanianSharedLink.linkPreview;

/** A story by inkwolf with a two-sentence blurb. */
const story: ShareLineFacts = {
  title: 'The Salt Mine Choir',
  chapterTitle: null,
  writerName: 'inkwolf',
  genre: 'mystery',
  blurb:
    'Every winter the choir sings at the bottom of the salt mine. This year one voice is missing.',
  isMature: false,
  isClassic: false,
  isChapter: false,
};

describe('the line under a shared card', () => {
  it('starts a story with its blurb’s first sentence, then says what it is and what to do', () => {
    expect(shareLine(story, english, 'Example')).toBe(
      'Every winter the choir sings at the bottom of the salt mine. Mystery by inkwolf. Read free on Example.',
    );
  });

  it('says "for mature readers" on an 18+ story and never "free" twice', () => {
    const line = shareLine({ ...story, isMature: true, genre: 'romance' }, english, 'Example');
    expect(line).toContain('Romance for mature readers by inkwolf. Read it on Example.');
  });

  it('names a chapter and its story, without the blurb', () => {
    const chapter = { ...story, isChapter: true, chapterTitle: 'Chapter 15' };
    expect(shareLine(chapter, english, 'Example')).toBe(
      'Chapter 15 of The Salt Mine Choir, by inkwolf. Read it free on Example.',
    );
  });

  it('calls a classic a classic', () => {
    const classic = {
      ...story,
      title: 'A Christmas Carol',
      writerName: 'Charles Dickens',
      isClassic: true,
    };
    expect(shareLine(classic, english, 'Example')).toBe(
      'A Christmas Carol by Charles Dickens. Read the whole classic free on Example.',
    );
  });

  it('cuts a long blurb at a word so the line stays within 140 characters', () => {
    const long = {
      ...story,
      blurb: `${'A very long opening sentence that goes on '.repeat(6)}and on.`,
    };
    const line = shareLine(long, english, 'Example');
    expect(line.length).toBeLessThanOrEqual(SHARE_LINE_LENGTH);
    expect(line).toMatch(/… Mystery by inkwolf\. Read free on Example\.$/);
  });

  it('leaves the blurb out when there is none, and says "story" without a genre', () => {
    expect(shareLine({ ...story, blurb: null, genre: null }, english, 'Example')).toBe(
      'Story by inkwolf. Read free on Example.',
    );
  });

  it('speaks Romanian for a story in Romanian', () => {
    expect(shareLine({ ...story, blurb: null, genre: 'mister' }, romanian, 'Example')).toBe(
      'Mister de inkwolf. Citește gratuit pe Example.',
    );
  });
});
