/**
 * Makes a classic's file from the first chapter to the finished bytes (story S1-E5-31).
 *
 * The steps: read the chapters, ask classic_download() once more, draw the cover, plan the pages and
 * let the background worker make the EPUB or the PDF. Everything happens in the reader's browser:
 * nothing is uploaded, stored or written down about who downloaded what.
 * One missing chapter, a changed text or a stop means no file at all, never half a book.
 * Who calls it: useClassicDownloadRun.ts, which loads this file only after a press on Download. What
 * it calls: readChapters.ts, bookCover.ts and src/lib/book-file/.
 */
import { brand } from '@/config/brand';
import { fetchChapter } from '@/features/reading/api/chapter';
import type { StoryPageData } from '@/features/reading/api/storyPage';
import { makeBookFile } from '@/lib/book-file/makeBookFile';
import { planBookFile, type BookChapterSource, type BookFacts } from '@/lib/book-file/planBookFile';
import { chapterHeading, chapterUnitOf } from '@/lib/chapter-kinds';
import { languageNameIn } from '@/lib/language-names';
import type { AppSupabaseClient } from '@/lib/supabase';

import { fetchClassicDownload, type ClassicDownloadAnswer } from '../api/classicDownload';

import { drawClassicCover } from './bookCover';
import { bookFileWordsFor, type Translate } from './bookFileWords';
import { classicFileName, readableChapters } from './classicBook';
import { readChapters, type WholeChapter } from './readChapters';
import { sourceTitleWithSite } from './sourceSite';

/** What the reader picked. */
export interface ClassicDownloadChoice {
  /** The one chapter's code, or null for the whole book. */
  chapterCode: string | null;
  format: 'epub' | 'pdf';
}

/** What the work needs besides the choice. */
export interface ClassicDownloadTools {
  client: AppSupabaseClient;
  t: Translate;
  languageCode: string;
  onChapter: (arrived: number) => void;
  signal: AbortSignal;
}

/** The finished file, or why there is none. */
export type ClassicDownloadResult =
  | { result: 'made'; fileName: string; blob: Blob }
  | { result: 'noPdf'; reason: 'letters' | 'length' }
  /** The book may not be downloaded any more, or its text changed on the way. */
  | { result: 'unavailable' }
  | { result: 'failed' };

const fileTypes = { epub: 'application/epub+zip', pdf: 'application/pdf' } as const;

/** The name that may stand nowhere in a file whose source is named only on the site (LEGAL). */
const unnamedSource = /project\s+gutenberg|gutenberg\.org|gutenberg-tm/i;

/**
 * Whether a file would name the source that it may not name (Laura, LEGAL, 26 Dec 2026).
 *
 * @param answer - the book's facts
 * @param texts - every text that goes into the file
 * @returns true when such a book holds the name
 */
export function namesUnnamedSource(answer: ClassicDownloadAnswer, texts: string[]): boolean {
  return answer.page_text === 'unnamed' && texts.some((text) => unnamedSource.test(text));
}

/** The source and its license, by the kind of page text the database chose. */
function creditOf(answer: ClassicDownloadAnswer): Pick<BookFacts, 'source' | 'licence'> {
  const { source_title: title, source_url: url, licence_name: name, licence_url: link } = answer;
  // A source the file may not name stays out whole, its site's name included.
  const source =
    answer.page_text === 'unnamed' || title === null || url === null
      ? null
      : { title: sourceTitleWithSite(title, url), url };
  const asksForCredit = answer.page_text === 'cc_by' || answer.page_text === 'cc_by_sa';
  const licence =
    asksForCredit && name !== null && link !== null
      ? { name, url: link, mustShareAlike: answer.page_text === 'cc_by_sa' }
      : null;
  return { source, licence };
}

/**
 * The open license of the translation itself, by the address of its page at Creative Commons.
 *
 * @param answer - what classic_download() said
 * @returns the license and which of LEGAL's words it needs, or null for any other book
 */
export function translationLicenceOf(
  answer: ClassicDownloadAnswer,
): BookFacts['translationLicence'] {
  const name = answer.translation_licence_name ?? null;
  const url = answer.translation_licence_url ?? null;
  if (name === null || url === null) return null;
  if (url.includes('/publicdomain/zero/')) return { name, url, kind: 'zero' };
  return { name, url, kind: url.includes('/licenses/by-sa/') ? 'by-sa' : 'by' };
}

/** The newest change among the chapters, for the file's own date. */
function newestChange(chapters: WholeChapter[]): string {
  const changes = chapters.map((chapter) => chapter.editedAt ?? chapter.publishedAt ?? '');
  // The dates are all ISO texts in one time zone, so the last in the alphabet is the newest.
  return changes.sort().at(-1) ?? '';
}

/** The facts of the book for the plan. */
function factsOf(
  story: StoryPageData,
  answer: ClassicDownloadAnswer,
  chapters: WholeChapter[],
  order: { chapterCode: string | null; languageCode: string },
): BookFacts {
  const bookUrl = `${brand.siteUrl}/s/${story.slug}`;
  const isNamedLanguage = answer.is_translation && answer.original_language !== null;
  return {
    title: story.title,
    author: story.writer.displayName,
    languageCode: story.languageCode,
    bookUrl,
    chapterUrl: order.chapterCode === null ? null : `${bookUrl}/${order.chapterCode}`,
    textChangedAt: newestChange(chapters),
    isTranslation: answer.is_translation,
    translatorName: answer.translator_name,
    originalLanguageName: isNamedLanguage
      ? languageNameIn(answer.original_language ?? '', order.languageCode)
      : null,
    firstPublishedYear: answer.first_published_year,
    ...creditOf(answer),
    translationLicence: translationLicenceOf(answer),
    playCast: chapters.find((chapter) => chapter.layout === 'play')?.playCast ?? [],
  };
}

/** The chapters as the plan takes them, named as the site names them ("Chapter 3", "Poem 3"). */
function chapterSources(
  story: StoryPageData,
  chapters: WholeChapter[],
  t: Translate,
): BookChapterSource[] {
  const unit = chapterUnitOf(story.categorySlug);
  return chapters.map((chapter) => ({
    place: chapterHeading(t, chapter, unit),
    number: chapter.kindNumber,
    title: chapter.title,
    markdown: chapter.body,
    layout: chapter.layout === 'play' || chapter.layout === 'poem' ? chapter.layout : 'prose',
    isCentredPoem: chapter.isCentredPoem,
  }));
}

/**
 * Makes the file.
 *
 * @param story - the story page's data
 * @param first - what classic_download() said when the button was drawn
 * @param choice - the whole book or one chapter, and the format
 * @param tools - the client, the texts, and how to report progress and stop
 * @returns the file, or why there is none
 * @throws ChapterStopError when a chapter doesn't arrive; an AbortError after Stop
 */
export async function downloadClassic(
  story: StoryPageData,
  first: ClassicDownloadAnswer,
  choice: ClassicDownloadChoice,
  tools: ClassicDownloadTools,
): Promise<ClassicDownloadResult> {
  const { client, t, languageCode, signal } = tools;
  // Step 1: the text, chapter by chapter, exactly as the reader gets it.
  const codes =
    choice.chapterCode === null
      ? readableChapters(story).map((chapter) => chapter.code)
      : [choice.chapterCode];
  const chapters = await readChapters(
    codes,
    (code) => fetchChapter(client, story.slug, code),
    tools,
  );
  // Step 2: ask again, because the text or the rights may have changed on the way.
  const answer = await fetchClassicDownload(client, story.slug);
  signal.throwIfAborted();
  if (answer === null || answer.version !== first.version) return { result: 'unavailable' };
  const texts = chapters.flatMap((chapter) => [chapter.title, chapter.body]);
  if (namesUnnamedSource(answer, [story.title, ...texts])) return { result: 'unavailable' };
  // Step 3: the pages and the cover.
  const words = bookFileWordsFor(t, languageCode, {
    author: answer.author,
    nameOnPage: story.writer.displayName,
    unit: chapterUnitOf(story.categorySlug),
  });
  const sources = chapterSources(story, chapters, t);
  const facts = factsOf(story, answer, chapters, { ...choice, languageCode });
  const plan = planBookFile(facts, sources, words);
  const cover = await drawClassicCover({ ...story, author: story.writer.displayName });
  // Step 4: the file, in the background worker.
  const made = await makeBookFile({ plan, cover, format: choice.format }, signal);
  if (made.result !== 'made') return made;
  const chapterName = choice.chapterCode === null ? null : (sources[0]?.place ?? null);
  return {
    result: 'made',
    fileName: classicFileName(story.title, chapterName, choice.format),
    blob: new Blob([made.file], { type: fileTypes[choice.format] }),
  };
}
