/**
 * A small made-up book for the tests of the book file (story S1-E5-31): a prose chapter with a
 * footnote and a quotation, a poem with indents and a play with its characters, all invented.
 * Who uses it: planBookFile.test.ts, bookFileToEpub.test.ts and bookFileToPdf.test.ts.
 */
import type { BookChapterSource, BookFacts, BookFileWords } from './planBookFile';

/** The words around the book in English, as the locale files write them. */
export const exampleWords: BookFileWords = {
  languageCode: 'en',
  productName: 'the site',
  coverDescription: (title, author) => `${title} by ${author}`,
  byAuthor: 'by Ana Lind',
  translatedBy: (translator) => `Translated by ${translator}`,
  translatedFromBy: (language, translator) => `Translated from ${language} by ${translator}`,
  holdsOneChapter: (chapterName) => `This file holds one chapter: ${chapterName}.`,
  firstPublished: (year) => `First published in ${year}.`,
  originalFirstPublished: (year) => `The original was first published in ${year}.`,
  sourceEdition: (sourceTitle) => `Source edition: ${sourceTitle}`,
  sourceOnBookPage: 'The source is named on the book’s page on the site.',
  shareAlikeCredit: (licenceName) => `Its contributors share their work under ${licenceName}.`,
  credit: (licenceName) => `It is shared under ${licenceName}.`,
  rights: 'As far as we know, this work is free of copyright.',
  rightsOfTranslation: 'As far as we know, this work and its translation are free of copyright.',
  rightsOfOpenTranslation: (kind, licenceName) => `Translation (${kind}) under ${licenceName}.`,
  madeThisFile: 'The site made this file and changed the layout.',
  readItOn: (address) => `Read it on the site: ${address}`,
  contents: 'Contents',
  characters: 'Characters',
  lastLine: (title) => `Read and talk about ${title} on the site`,
};

/** The book: a translation from a source that asks for credit. */
export const exampleFacts: BookFacts = {
  title: 'The Lamp & the River',
  author: 'Ana Lind',
  languageCode: 'en',
  bookUrl: 'https://example.com/s/the-lamp',
  chapterUrl: null,
  textChangedAt: '2026-12-20T08:15:30.123Z',
  isTranslation: true,
  translatorName: 'Ion Berg',
  originalLanguageName: 'Swedish',
  firstPublishedYear: 1862,
  source: { title: 'The Lamp, 1862 edition', url: 'https://source.example/lamp' },
  licence: {
    name: 'CC BY-SA 4.0',
    url: 'https://creativecommons.org/licenses/by-sa/4.0/',
    mustShareAlike: true,
  },
  translationLicence: null,
  playCast: [
    { name: 'Mara', note: 'keeps the lamp' },
    { name: 'Tom', note: '' },
  ],
};

/** Three chapters: prose, a poem and a play. */
export const exampleChapters: BookChapterSource[] = [
  {
    place: 'Chapter 1',
    number: 1,
    title: 'The bridge',
    layout: 'prose',
    isCentredPoem: false,
    markdown:
      'The lamp was *lit* and **bright**[It was an oil lamp.](footnote:).\n\nThe river <b>rose</b> & fell.\n\n***\n\n> “Go home,” it said.\n\n- a rope\n- a boat',
  },
  {
    place: 'Chapter 2',
    number: 2,
    title: 'Chapter 2',
    layout: 'poem',
    isCentredPoem: false,
    markdown:
      'The river runs,\\\n\u00a0\u00a0\u00a0\u00a0the river stays,\\\nthe lamp is out.\n\nThe night is long.',
  },
  {
    place: 'Chapter 3',
    number: 3,
    title: 'At the door',
    layout: 'play',
    isCentredPoem: false,
    markdown:
      '## Act one\n\n*A door. Rain.*\n\n**MARA:** Who is there?\n\n**TOM:** Only me.\n\n*He comes in.*',
  },
];
