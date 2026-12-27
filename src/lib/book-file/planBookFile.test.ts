/**
 * Tests for the plan of a downloaded classic (story S1-E5-31): the pages of board B29c in order,
 * Laura's publisher's page line by line, and the pieces of prose, poems and plays.
 */
import { describe, expect, it } from 'vitest';

import type { BookPage, BookRun } from './bookFileTypes';
import { exampleChapters, exampleFacts, exampleWords } from './bookFileExample';
import { planBookFile, type BookFacts } from './planBookFile';

/** The page of one kind, for a book with some facts changed. */
function pageOf<Kind extends BookPage['kind']>(
  kind: Kind,
  changes: Partial<BookFacts> = {},
  chapters = exampleChapters,
): Extract<BookPage, { kind: Kind }> {
  const plan = planBookFile({ ...exampleFacts, ...changes }, chapters, exampleWords);
  const page = plan.pages.find((candidate) => candidate.kind === kind);
  if (page === undefined) throw new Error(`No ${kind} page`);
  return page as Extract<BookPage, { kind: Kind }>;
}

/** Runs as plain words. */
function wordsOf(runs: BookRun[]): string {
  return runs.map((run) => run.text).join('');
}

/** The publisher's page as lines of plain words. */
function publisherLines(changes: Partial<BookFacts> = {}, chapters = exampleChapters): string[] {
  return pageOf('publisher', changes, chapters).paragraphs.map(wordsOf);
}

describe('the plan of a downloaded classic', () => {
  it('has the cover, title page, publisher’s page, contents, chapters and last page', () => {
    const plan = planBookFile(exampleFacts, exampleChapters, exampleWords);
    expect(plan.pages.map((page) => page.kind)).toEqual([
      'cover',
      'title',
      'publisher',
      'contents',
      'chapter',
      'chapter',
      'chapter',
      'last',
    ]);
    expect(plan.identifier).toBe('https://example.com/s/the-lamp');
  });

  it('names the chapter on the first pages of a file with one chapter, without contents', () => {
    const chapterUrl = 'https://example.com/s/the-lamp/abcd1234';
    const [chapter] = exampleChapters;
    const chapters = chapter === undefined ? [] : [chapter];
    const plan = planBookFile({ ...exampleFacts, chapterUrl }, chapters, exampleWords);
    expect(plan.pages.map((page) => page.kind)).toEqual([
      'cover',
      'title',
      'publisher',
      'chapter',
      'last',
    ]);
    expect(plan.identifier).toBe(chapterUrl);
    expect(pageOf('title', { chapterUrl }, chapters).chapter).toEqual({
      place: 'Chapter 1',
      title: 'The bridge',
    });
    expect(publisherLines({ chapterUrl }, chapters)[1]).toBe(
      'This file holds one chapter: Chapter 1: The bridge.',
    );
  });

  it('writes Laura’s publisher’s page line by line for a translation with a license', () => {
    expect(publisherLines()).toEqual([
      'The Lamp & the River\nby Ana Lind',
      'Translated from Swedish by Ion Berg',
      'The original was first published in 1862.',
      'Source edition: The Lamp, 1862 edition\nIts contributors share their work under CC BY-SA 4.0.',
      'As far as we know, this work and its translation are free of copyright.',
      'The site made this file and changed the layout.',
      'Read it on the site: example.com/s/the-lamp',
    ]);
  });

  it('gives an open-license translation its own rights line, with the license as a link', () => {
    const url = 'https://creativecommons.org/licenses/by/3.0/';
    const translationLicence = { name: 'CC BY 3.0', url, kind: 'by' as const };
    expect(publisherLines({ translationLicence })[4]).toBe('Translation (by) under CC BY 3.0.');
    expect(pageOf('publisher', { translationLicence }).paragraphs[4]).toContainEqual({
      text: 'CC BY 3.0',
      link: url,
    });
  });

  it('links the source, the license and the book', () => {
    const links = pageOf('publisher')
      .paragraphs.flat()
      .filter((run) => run.link !== undefined);
    expect(links).toEqual([
      { text: 'The Lamp, 1862 edition', link: 'https://source.example/lamp' },
      { text: 'CC BY-SA 4.0', link: 'https://creativecommons.org/licenses/by-sa/4.0/' },
      { text: 'example.com/s/the-lamp', link: 'https://example.com/s/the-lamp' },
    ]);
  });

  it('leaves out the lines whose facts are missing', () => {
    const lines = publisherLines({
      isTranslation: false,
      translatorName: null,
      firstPublishedYear: null,
      source: null,
      licence: null,
    });
    expect(lines).toEqual([
      'The Lamp & the River\nby Ana Lind',
      'The source is named on the book’s page on the site.',
      'As far as we know, this work is free of copyright.',
      'The site made this file and changed the layout.',
      'Read it on the site: example.com/s/the-lamp',
    ]);
  });

  it('gives an original work its own year', () => {
    expect(publisherLines({ isTranslation: false, translatorName: null })[1]).toBe(
      'First published in 1862.',
    );
  });

  it('lists numbered chapters by title and names one without a title by its place', () => {
    expect(pageOf('contents').entries).toEqual([
      { number: 1, title: 'The bridge', chapterIndex: 0 },
      { number: null, title: 'Chapter 2', chapterIndex: 1 },
      { number: 3, title: 'At the door', chapterIndex: 2 },
    ]);
  });

  it('puts the characters before the first chapter that is a play', () => {
    const plan = planBookFile(exampleFacts, exampleChapters, exampleWords);
    const casts = plan.pages.flatMap((page) => (page.kind === 'chapter' ? [page.cast] : []));
    expect(casts).toEqual([null, null, { heading: 'Characters', members: exampleFacts.playCast }]);
  });

  it('runs an Arabic book from right to left', () => {
    const plan = planBookFile(
      { ...exampleFacts, languageCode: 'ar' },
      exampleChapters,
      exampleWords,
    );
    expect(plan.isRightToLeft).toBe(true);
  });
});

describe('the pieces of a chapter', () => {
  const chapters = planBookFile(exampleFacts, exampleChapters, exampleWords).pages.flatMap(
    (page) => (page.kind === 'chapter' ? [page.blocks] : []),
  );

  it('keeps bold, italics, quotes, lists, scene breaks and footnotes of prose', () => {
    expect(chapters[0]).toEqual([
      {
        kind: 'paragraph',
        runs: [
          { text: 'The lamp was ' },
          { text: 'lit', isItalic: true },
          { text: ' and ' },
          { text: 'bright', isBold: true },
          { text: '1', noteNumber: 1 },
          { text: '.' },
        ],
      },
      expect.objectContaining({ kind: 'paragraph' }),
      { kind: 'sceneBreak' },
      { kind: 'quote', blocks: [{ kind: 'paragraph', runs: [{ text: '“Go home,” it said.' }] }] },
      expect.objectContaining({ kind: 'list', isNumbered: false }),
      { kind: 'notes', notes: ['It was an oil lamp.'] },
    ]);
  });

  it('keeps every line, indent and stanza of a poem', () => {
    expect(chapters[1]).toEqual([
      {
        kind: 'stanza',
        isCentred: false,
        lines: [
          { indentSteps: 0, runs: [{ text: 'The river runs,' }] },
          { indentSteps: 1, runs: [{ text: 'the river stays,' }] },
          { indentSteps: 0, runs: [{ text: 'the lamp is out.' }] },
        ],
      },
      {
        kind: 'stanza',
        isCentred: false,
        lines: [{ indentSteps: 0, runs: [{ text: 'The night is long.' }] }],
      },
    ]);
  });

  it('keeps the names, acts and directions of a play', () => {
    expect(chapters[2]).toEqual([
      { kind: 'heading', level: 2, isCentred: true, runs: [{ text: 'Act one' }] },
      { kind: 'direction', isCentred: true, runs: [{ text: 'A door. Rain.' }] },
      { kind: 'speech', name: 'MARA', runs: [{ text: 'Who is there?' }] },
      { kind: 'speech', name: 'TOM', runs: [{ text: 'Only me.' }] },
      { kind: 'direction', isCentred: false, runs: [{ text: 'He comes in.' }] },
    ]);
  });
});
