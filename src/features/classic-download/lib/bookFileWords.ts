/**
 * The words printed in a downloaded classic, in the reader's language (story S1-E5-31).
 *
 * The publisher's page is Laura's text (LEGAL, 26 and 27 Dec 2026): change a line only with a new
 * yes from LEGAL, in every language.
 * Who calls it: downloadClassic.ts. What it calls: the classicDownload texts and the brand config.
 */
import { brand } from '@/config/brand';
import type { BookFileWords } from '@/lib/book-file/planBookFile';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import type { ClassicDownloadAnswer } from '../api/classicDownload';

/** The translate function of the classicDownload texts. */
export type Translate = (key: string, options?: Record<string, unknown>) => string;

/** The database's words for a book whose author nobody knows. */
const unknownAuthor = /^(anonymous|unknown)\b/i;

/**
 * "by Victor Hugo"; "by an unknown author"; or the page's own words, such as "Traditional".
 *
 * @param t - the texts
 * @param author - the author as the database has it
 * @param nameOnPage - the author as the book's page shows it
 * @returns the line under the title
 */
function byAuthorLine(
  t: Translate,
  author: ClassicDownloadAnswer['author'],
  nameOnPage: string,
): string {
  if (!author.is_collection) return t('file.byAuthor', { author: nameOnPage });
  return unknownAuthor.test(author.name) ? t('file.byUnknownAuthor') : nameOnPage;
}

/**
 * The words for one book.
 *
 * @param t - the texts of the classicDownload namespace
 * @param languageCode - the interface language
 * @param book - the author as the database has it and as the page shows it, and the unit: a book
 *   of poems "holds one poem"
 * @returns the words the plan fills in
 */
export function bookFileWordsFor(
  t: Translate,
  languageCode: string,
  book: { author: ClassicDownloadAnswer['author']; nameOnPage: string; unit: ChapterUnit },
): BookFileWords {
  return {
    languageCode,
    productName: brand.productName,
    coverDescription: (title, name) => t('file.coverDescription', { title, author: name }),
    byAuthor: byAuthorLine(t, book.author, book.nameOnPage),
    translatedBy: (translator) => t('file.translatedBy', { translator }),
    translatedFromBy: (language, translator) =>
      t('file.translatedFromBy', { language, translator }),
    holdsOneChapter: (chapterName) =>
      t('file.holdsOneChapter', { chapterName, ...unitContext(book.unit) }),
    firstPublished: (year) => t('file.firstPublished', { year }),
    originalFirstPublished: (year) => t('file.originalFirstPublished', { year }),
    sourceEdition: (sourceTitle) => t('file.sourceEdition', { sourceTitle }),
    sourceOnBookPage: t('file.sourceOnBookPage'),
    shareAlikeCredit: (licence) => t('file.shareAlikeCredit', { licence }),
    credit: (licence) => t('file.credit', { licence }),
    rights: t('file.rights'),
    rightsOfTranslation: t('file.rightsOfTranslation'),
    rightsOfOpenTranslation: (kind, licence) =>
      t(`file.rightsOfOpenTranslation.${kind}`, { licence }),
    madeThisFile: t('file.madeThisFile'),
    readItOn: (address) => t('file.readItOn', { address }),
    contents: t('file.contents'),
    characters: t('file.characters'),
    lastLine: (title) => t('file.lastLine', { title }),
  };
}
