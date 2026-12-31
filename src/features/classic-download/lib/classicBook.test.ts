/** Tests for which classics may have a download, and for the file's name (story S1-E5-31). */
import { describe, expect, it } from 'vitest';

import { classicChapter, classicStory } from '../classicFixtures';

import { classicFileName, hasNoPdfFont, mayHaveDownload, readableChapters } from './classicBook';

describe('mayHaveDownload', () => {
  it('says yes to a public classic of prose, poems and plays', () => {
    const chapters = [
      classicChapter(1),
      classicChapter(2, { layout: 'poem' }),
      classicChapter(3, { layout: 'play' }),
    ];
    expect(mayHaveDownload(classicStory({ chapters }))).toBe(true);
  });

  it("says no to a member's story", () => {
    const story = classicStory();
    const writer = { ...story.writer, classicAuthor: null };
    expect(mayHaveDownload({ ...story, writer })).toBe(false);
  });

  it('says no where the book is hidden, not public or without chapters', () => {
    expect(mayHaveDownload(classicStory({ unavailableHere: true }))).toBe(false);
    expect(mayHaveDownload(classicStory({ isPublic: false }))).toBe(false);
    expect(mayHaveDownload(classicStory({ chapters: [] }))).toBe(false);
  });

  it('says no when a chapter is not translated or is a recipe', () => {
    const untranslated = [classicChapter(1), classicChapter(2, { isTranslated: false })];
    const recipes = [classicChapter(1), classicChapter(2, { layout: 'recipe' })];
    expect(mayHaveDownload(classicStory({ chapters: untranslated }))).toBe(false);
    expect(mayHaveDownload(classicStory({ chapters: recipes }))).toBe(false);
  });
});

describe('readableChapters', () => {
  it('leaves out drafts', () => {
    const chapters = [classicChapter(1), classicChapter(2, { status: 'draft' })];
    expect(readableChapters(classicStory({ chapters }))).toHaveLength(1);
  });
});

describe('hasNoPdfFont', () => {
  it('knows the languages the PDF cannot draw, with or without a region', () => {
    expect(['ja', 'zh-TW', 'khm', 'my'].every(hasNoPdfFont)).toBe(true);
    expect(['en', 'ro', 'ar', 'hi', 'th'].some(hasNoPdfFont)).toBe(false);
  });
});

describe('classicFileName', () => {
  it('drops accents from Latin letters only', () => {
    expect(classicFileName('Les Misérables', null, 'epub')).toBe('Les Miserables.epub');
    expect(classicFileName('Învierea și țara', null, 'pdf')).toBe('Invierea si tara.pdf');
    expect(classicFileName('हिन्दी', null, 'pdf')).toBe('हिन्दी.pdf');
  });

  it('names the one chapter', () => {
    expect(classicFileName('The Storm', 'Chapter 3', 'epub')).toBe('The Storm, Chapter 3.epub');
  });

  it('leaves out letters that computers refuse, and never ends in a dot', () => {
    expect(classicFileName('What? A/B: "C"...', null, 'epub')).toBe('What A B C.epub');
    expect(classicFileName('???', null, 'epub')).toBe('book.epub');
  });

  it('cuts a very long title', () => {
    expect(classicFileName('a'.repeat(300), null, 'pdf')).toBe(`${'a'.repeat(100)}.pdf`);
  });

  it('cuts a long Chinese title at 200 bytes, because a letter takes 3', () => {
    expect(classicFileName('書'.repeat(99), null, 'epub')).toBe(`${'書'.repeat(66)}.epub`);
  });

  it('keeps a Bengali letter and its vowel sign together where it cuts', () => {
    // "ক" takes 3 bytes and "কি" 6, so 32 of them make 195. The next "ক" alone would still fit
    // (198 bytes), but without its vowel sign it would be another letter.
    expect(classicFileName(`ক${'কি'.repeat(60)}`, null, 'pdf')).toBe(`ক${'কি'.repeat(32)}.pdf`);
  });
});
