/**
 * Works out the pages of a downloaded classic (story S1-E5-31; boards B29c, "Inside the file"):
 * cover, title page, publisher's page, contents, chapters, last page.
 *
 * The publisher's page follows Laura's words of 26 and 27 December 2026 (LEGAL): a line whose fact
 * is missing is left out, a book from a source that asks for credit carries it with its license,
 * and there is no ISBN, no copyright sign and no day of the download.
 * Nothing about the reader goes in: the plan only knows the book.
 * Who calls it: src/features/classic-download/. What it calls: chapterToBlocks().
 */
import type { CastMember } from '@/schemas/playCast';
import { textDirectionOf } from '@/lib/text-direction';

import type {
  BookContentsEntry,
  BookFilePlan,
  BookHeading,
  BookPage,
  BookRun,
} from './bookFileTypes';
import { chapterToBlocks, type BookChapterLayout } from './chapterToBlocks';

/** One chapter as the reader received it. */
export interface BookChapterSource extends BookChapterLayout {
  /** "Chapter 3" or "Prologue", in the reader's language. */
  place: string;
  /** The number for the contents; null for a prologue or another named part. */
  number: number | null;
  /** The chapter's own title; empty when it has none. */
  title: string;
  markdown: string;
}

/** The three open licenses a translation can have; each has its own words (LEGAL, 27 Dec 2026). */
export type OpenLicenceKind = 'by' | 'by-sa' | 'zero';

/** The book's facts, from the story page and classic_download(). */
export interface BookFacts {
  title: string;
  author: string;
  languageCode: string;
  /** The book's public address, and the address of the one chapter when the file holds only one. */
  bookUrl: string;
  chapterUrl: string | null;
  /** The newest date among the chapters, as an ISO date and time. */
  textChangedAt: string;
  isTranslation: boolean;
  translatorName: string | null;
  /** "French", in the reader's language; null when the original's language isn't known. */
  originalLanguageName: string | null;
  firstPublishedYear: number | null;
  /** The source and its license. A null source is named only on the book's page on the site. */
  source: { title: string; url: string } | null;
  licence: { name: string; url: string; mustShareAlike: boolean } | null;
  /** The translation's own open license (S1-E5-40); null for any other book. */
  translationLicence: { name: string; url: string; kind: OpenLicenceKind } | null;
  playCast: CastMember[];
}

/** The words around the book, translated; each function fills in its own blanks. */
export interface BookFileWords {
  languageCode: string;
  productName: string;
  coverDescription: (title: string, author: string) => string;
  /** "by Victor Hugo", or "by an unknown author". */
  byAuthor: string;
  translatedBy: (translator: string) => string;
  translatedFromBy: (language: string, translator: string) => string;
  holdsOneChapter: (chapterName: string) => string;
  firstPublished: (year: number) => string;
  originalFirstPublished: (year: number) => string;
  sourceEdition: (sourceTitle: string) => string;
  sourceOnBookPage: string;
  shareAlikeCredit: (licenceName: string) => string;
  credit: (licenceName: string) => string;
  rights: string;
  rightsOfTranslation: string;
  rightsOfOpenTranslation: (kind: OpenLicenceKind, licenceName: string) => string;
  madeThisFile: string;
  readItOn: (address: string) => string;
  contents: string;
  characters: string;
  lastLine: (title: string) => string;
}

/** An address as people read it: without "https://". */
function shownAddress(url: string): string {
  return url.replace(/^https?:\/\//, '');
}

/**
 * A finished sentence with one part of it as a link.
 *
 * @param sentence - the whole sentence, the linked words included
 * @param linkText - the words that carry the link
 * @param url - where the link goes
 * @returns the sentence in up to three pieces; one plain piece when the words aren't in it
 */
function withLink(sentence: string, linkText: string, url: string): BookRun[] {
  // The last place, because the sentence puts the name after its own words ("Source edition: …").
  const start = sentence.lastIndexOf(linkText);
  if (linkText === '' || start === -1) return [{ text: sentence }];
  const pieces: BookRun[] = [
    { text: sentence.slice(0, start) },
    { text: linkText, link: url },
    { text: sentence.slice(start + linkText.length) },
  ];
  return pieces.filter((piece) => piece.text !== '');
}

/** "Chapter 3: The storm" on one line, from the heading's two parts. */
export function headingOnOneLine(heading: BookHeading): string {
  return [heading.place, heading.title].filter((part) => part !== null).join(': ');
}

/** The heading of a chapter: a title that only repeats the place isn't printed twice. */
function headingOf(chapter: BookChapterSource): BookHeading {
  const title = chapter.title.trim();
  const repeatsPlace = title.toLocaleLowerCase() === chapter.place.toLocaleLowerCase();
  return { place: chapter.place, title: title === '' || repeatsPlace ? null : title };
}

/** The contents' line for a chapter: "3" and its title, or the name of a prologue. */
function contentsEntry(chapter: BookChapterSource, chapterIndex: number): BookContentsEntry {
  const heading = headingOf(chapter);
  // A numbered chapter shows its number and title; without a title its place says it all.
  if (chapter.number !== null && heading.title !== null) {
    return { number: chapter.number, title: heading.title, chapterIndex };
  }
  return { number: null, title: headingOnOneLine(heading), chapterIndex };
}

/** Who translated it and when it was first published. */
function editionParagraphs(facts: BookFacts, words: BookFileWords): BookRun[][] {
  const paragraphs: BookRun[][] = [];
  if (facts.translatorName !== null) {
    const line =
      facts.originalLanguageName === null
        ? words.translatedBy(facts.translatorName)
        : words.translatedFromBy(facts.originalLanguageName, facts.translatorName);
    paragraphs.push([{ text: line }]);
  }
  if (facts.firstPublishedYear !== null) {
    // The site knows only the original's year, so a translation says whose year it is.
    const line = facts.isTranslation
      ? words.originalFirstPublished(facts.firstPublishedYear)
      : words.firstPublished(facts.firstPublishedYear);
    paragraphs.push([{ text: line }]);
  }
  return paragraphs;
}

/** The source with its credit, or the line that sends the reader to the book's page. */
function sourceParagraph(facts: BookFacts, words: BookFileWords): BookRun[] {
  const { source, licence } = facts;
  if (source === null) return [{ text: words.sourceOnBookPage }];
  const sourceLine = withLink(words.sourceEdition(source.title), source.title, source.url);
  if (licence === null) return sourceLine;
  const credit = licence.mustShareAlike
    ? words.shareAlikeCredit(licence.name)
    : words.credit(licence.name);
  return [...sourceLine, { text: '\n' }, ...withLink(credit, licence.name, licence.url)];
}

/** Whether the work is free, and under which license an open-license translation is shared. */
function rightsParagraph(facts: BookFacts, words: BookFileWords): BookRun[] {
  const licence = facts.translationLicence;
  if (licence !== null) {
    const line = words.rightsOfOpenTranslation(licence.kind, licence.name);
    return withLink(line, licence.name, licence.url);
  }
  return [{ text: facts.isTranslation ? words.rightsOfTranslation : words.rights }];
}

/** The publisher's page, in Laura's order. */
function publisherPage(
  facts: BookFacts,
  words: BookFileWords,
  onlyChapter: BookHeading | null,
): BookPage {
  const address = shownAddress(facts.bookUrl);
  const chapterLine =
    onlyChapter === null ? [] : [[{ text: words.holdsOneChapter(headingOnOneLine(onlyChapter)) }]];
  return {
    kind: 'publisher',
    paragraphs: [
      [{ text: facts.title, isBold: true }, { text: `\n${words.byAuthor}` }],
      ...chapterLine,
      ...editionParagraphs(facts, words),
      sourceParagraph(facts, words),
      rightsParagraph(facts, words),
      [{ text: words.madeThisFile }],
      withLink(words.readItOn(address), address, facts.bookUrl),
    ],
  };
}

/** The chapters' pages; a play's characters stand before its first play chapter. */
function chapterPages(
  facts: BookFacts,
  chapters: BookChapterSource[],
  words: BookFileWords,
): BookPage[] {
  const firstPlay = chapters.findIndex((chapter) => chapter.layout === 'play');
  return chapters.map((chapter, index) => ({
    kind: 'chapter',
    heading: headingOf(chapter),
    cast:
      index === firstPlay && facts.playCast.length > 0
        ? { heading: words.characters, members: facts.playCast }
        : null,
    blocks: chapterToBlocks(chapter.markdown, chapter),
  }));
}

/**
 * The plan of the file.
 *
 * @param facts - the book
 * @param chapters - every chapter of the book, or the one the reader picked
 * @param words - the words around it, in the reader's language
 * @returns the pages in order
 */
export function planBookFile(
  facts: BookFacts,
  chapters: BookChapterSource[],
  words: BookFileWords,
): BookFilePlan {
  // Step 1: a file with one chapter names it on the first pages and needs no contents.
  const [firstChapter] = chapters;
  const isOneChapter = facts.chapterUrl !== null && firstChapter !== undefined;
  const onlyChapter = isOneChapter ? headingOf(firstChapter) : null;
  const contents: BookPage[] = isOneChapter
    ? []
    : [{ kind: 'contents', heading: words.contents, entries: chapters.map(contentsEntry) }];
  // Step 2: the pages in the order of board B29c.
  const pages: BookPage[] = [
    { kind: 'cover', description: words.coverDescription(facts.title, facts.author) },
    {
      kind: 'title',
      title: facts.title,
      author: facts.author,
      chapter: onlyChapter,
      translatorLine:
        facts.translatorName === null ? null : words.translatedBy(facts.translatorName),
      madeBy: words.productName,
    },
    publisherPage(facts, words, onlyChapter),
    ...contents,
    ...chapterPages(facts, chapters, words),
    {
      kind: 'last',
      line: words.lastLine(facts.title),
      link: { text: shownAddress(facts.bookUrl), url: facts.bookUrl },
    },
  ];
  // Step 3: the file's own details.
  return {
    title: facts.title,
    author: facts.author,
    languageCode: facts.languageCode,
    isRightToLeft: textDirectionOf(facts.languageCode) === 'rtl',
    wordsLanguageCode: words.languageCode,
    isWordsRightToLeft: textDirectionOf(words.languageCode) === 'rtl',
    identifier: facts.chapterUrl ?? facts.bookUrl,
    textChangedAt: facts.textChangedAt,
    pages,
  };
}
