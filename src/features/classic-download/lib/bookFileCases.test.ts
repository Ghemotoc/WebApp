/**
 * Runs the shared cases of contracts/rule-cases/book-file.json: the same book gives the same EPUB
 * on the website and in the apps (story S1-E16-32).
 *
 * The apps run the same file in BookFileCasesTest.kt, so a downloaded classic is the same from both.
 * A case that fails here means the website's file changed. Read the change, write the cases again
 * with `UPDATE_BOOK_FILE_CASES=1 npx vitest run bookFileCases`, then change the Kotlin port in
 * apps/kotlin/shared/ui/…/ui/bookfile/.
 * Who calls it: npm test. What it calls: the plan, the EPUB maker and the small name rules.
 */
import { readFileSync, writeFileSync } from 'node:fs';

import JSZip from 'jszip';
import { afterAll, describe, expect, it } from 'vitest';

import { bookFileToEpub } from '@/lib/book-file/bookFileToEpub';
import {
  planBookFile,
  type BookChapterSource,
  type BookFacts,
  type BookFileWords,
  type OpenLicenceKind,
} from '@/lib/book-file/planBookFile';

import { classicFileName } from './classicBook';
import { sourceTitleWithSite } from './sourceSite';

const casesFile = 'contracts/rule-cases/book-file.json';
const isUpdating = process.env['UPDATE_BOOK_FILE_CASES'] === '1';

/** The words of a case: sentences with "%1$s" and "%2$s" where the apps have their blanks. */
type SentenceWords = Record<Exclude<keyof BookFileWords, 'rightsOfOpenTranslation'>, string> & {
  rightsOfOpenTranslation: Record<OpenLicenceKind, string>;
};

interface BookFileCases {
  /** The two files that are the same in every book, line by line. */
  inEveryBook: Record<string, string[]>;
  books: {
    name: string;
    words: SentenceWords;
    facts: BookFacts;
    chapters: BookChapterSource[];
    /** The other text files of the EPUB. */
    expected: Record<string, string[]>;
  }[];
  fileNames: { title: string; chapterName: string | null; expected: string }[];
  sourceTitles: { title: string; url: string; expected: string }[];
}

const cases = JSON.parse(readFileSync(casesFile, 'utf8')) as BookFileCases;

/** Fills in a sentence's blanks in one go, so a value is never read as a blank. */
function filled(sentence: string, ...values: (string | number)[]): string {
  return sentence.replace(/%(\d)\$s/g, (blank, place: string) =>
    String(values[Number(place) - 1] ?? blank),
  );
}

/** The sentences as the functions the plan asks for. */
function wordsOf(sentences: SentenceWords): BookFileWords {
  const { productName } = sentences;
  return {
    languageCode: sentences.languageCode,
    productName,
    byAuthor: sentences.byAuthor,
    contents: sentences.contents,
    characters: sentences.characters,
    coverDescription: (title, author) => filled(sentences.coverDescription, title, author),
    translatedBy: (translator) => filled(sentences.translatedBy, translator),
    translatedFromBy: (language, name) => filled(sentences.translatedFromBy, language, name),
    holdsOneChapter: (chapterName) => filled(sentences.holdsOneChapter, chapterName),
    firstPublished: (year) => filled(sentences.firstPublished, year),
    originalFirstPublished: (year) => filled(sentences.originalFirstPublished, year),
    sourceEdition: (sourceTitle) => filled(sentences.sourceEdition, sourceTitle),
    sourceOnBookPage: filled(sentences.sourceOnBookPage, productName),
    shareAlikeCredit: (licence) => filled(sentences.shareAlikeCredit, licence),
    credit: (licence) => filled(sentences.credit, licence),
    rights: filled(sentences.rights, productName),
    rightsOfTranslation: filled(sentences.rightsOfTranslation, productName),
    rightsOfOpenTranslation: (kind, licence) =>
      filled(sentences.rightsOfOpenTranslation[kind], licence, productName),
    madeThisFile: filled(sentences.madeThisFile, productName),
    readItOn: (address) => filled(sentences.readItOn, productName, address),
    lastLine: (title) => filled(sentences.lastLine, title, productName),
  };
}

/** Every text file of an EPUB, line by line, in the order of the ZIP. */
async function textFilesOf(epub: Uint8Array): Promise<Record<string, string[]>> {
  const zip = await JSZip.loadAsync(epub);
  const names = Object.keys(zip.files).filter((name) => !name.endsWith('.jpg'));
  const texts = await Promise.all(names.map((name) => zip.file(name)?.async('string')));
  return Object.fromEntries(names.map((name, index) => [name, (texts[index] ?? '').split('\n')]));
}

/** Keeps a book's files as the new expected ones, the two unchanging ones apart. */
function keepExpected(book: BookFileCases['books'][number], files: Record<string, string[]>) {
  const isInEveryBook = ([name]: [string, string[]]) =>
    name === 'META-INF/container.xml' || name === 'OEBPS/style.css';
  cases.inEveryBook = Object.fromEntries(Object.entries(files).filter(isInEveryBook));
  book.expected = Object.fromEntries(Object.entries(files).filter((file) => !isInEveryBook(file)));
}

describe('the shared cases of a downloaded classic', () => {
  const cover = { data: new Uint8Array([1, 2, 3]), type: 'jpg', width: 2, height: 3 } as const;

  it.each(cases.books)('makes the EPUB of $name', async (book) => {
    const plan = planBookFile(book.facts, book.chapters, wordsOf(book.words));
    const files = await textFilesOf(await bookFileToEpub(plan, cover));
    if (isUpdating) keepExpected(book, files);
    expect(files).toEqual({ ...cases.inEveryBook, ...book.expected });
  });

  it.each(cases.fileNames)('names the file of "$title"', (testCase) => {
    const name = classicFileName(testCase.title, testCase.chapterName, 'epub');
    if (isUpdating) testCase.expected = name;
    expect(name).toBe(testCase.expected);
  });

  it.each(cases.sourceTitles)('names the site of $url', (testCase) => {
    const title = sourceTitleWithSite(testCase.title, testCase.url);
    if (isUpdating) testCase.expected = title;
    expect(title).toBe(testCase.expected);
  });

  afterAll(() => {
    if (isUpdating) writeFileSync(casesFile, `${JSON.stringify(cases, null, 2)}\n`);
  });
});
