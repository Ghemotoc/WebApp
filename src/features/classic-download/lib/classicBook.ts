/**
 * What the download needs to know about a classic, and the small choices around it (story
 * S1-E5-31). Light enough to load with the button; the file makers load after a press.
 *
 * Who calls it: the button, the dialog and downloadClassic.ts.
 */
import type { StoryPageChapter, StoryPageData } from '@/features/reading/api/storyPage';

/** Why a book has no PDF: its language, a rare letter or its length. */
export type NoPdfReason = 'language' | 'letters' | 'length';

/**
 * Languages whose letters no font of the PDF maker draws yet (Bella, BUGS, 26 Dec 2026: Burmese,
 * Khmer and Coptic; Chinese, Japanese and Korean until their large fonts are in). Known before the
 * chapters are read, so the choice isn't offered. The PDF maker still checks every letter.
 */
const languagesWithoutPdf: ReadonlySet<string> = new Set([
  ...['zh', 'zho', 'cmn', 'lzh', 'yue', 'ja', 'jpn', 'ko', 'kor'],
  ...['my', 'mya', 'km', 'khm', 'cop'],
]);

/** The layouts the file makers draw; a classic cookbook would lose its recipe tables. */
const layoutsInFiles: ReadonlySet<string> = new Set(['prose', 'play', 'poem']);

/** The chapters a reader can open, in order. */
export function readableChapters(story: StoryPageData): StoryPageChapter[] {
  return story.chapters.filter((chapter) => chapter.status === 'published');
}

/**
 * Whether the page should ask the database at all: a public classic whose every chapter can go in a
 * file. Members' stories never have a Download button (Robert, 26 Dec 2026: "the classics").
 *
 * @param story - the story page's data
 * @returns true for such a classic
 */
export function mayHaveDownload(story: StoryPageData): boolean {
  const chapters = readableChapters(story);
  return (
    story.writer.classicAuthor !== null &&
    story.isPublic &&
    !story.unavailableHere &&
    story.matureGate === null &&
    chapters.length > 0 &&
    chapters.every((chapter) => chapter.isTranslated && layoutsInFiles.has(chapter.layout))
  );
}

/**
 * Whether the book's language rules out a PDF.
 *
 * @param languageCode - the book's language, such as "ja" or "zh-TW"
 * @returns true when no font draws it
 */
export function hasNoPdfFont(languageCode: string): boolean {
  return languagesWithoutPdf.has(languageCode.split('-')[0]?.toLowerCase() ?? '');
}

/** Letters no computer allows in a file's name, and control characters. */
// eslint-disable-next-line no-control-regex -- control characters are what must go
const lettersNotInFileNames = /[\\/:*?"<>|\u0000-\u001f]/g;
/** Long enough for any title a shelf can show. */
const mostLettersInName = 100;
/**
 * Many systems save no file when its name is over 255 bytes, and a Chinese or Bengali letter takes
 * 3 (found in WebKit, 28 Dec 2026). 200 leaves room for the ending and for a browser's " (1)".
 */
const mostBytesInName = 200;
/** One letter with the marks that belong to it, such as a Bengali letter with its vowel sign. */
const letterWithItsMarks = /\P{Mark}\p{Mark}*/gu;

/**
 * The start of a name that every system can save, cut between two letters and never inside one.
 *
 * @param name - the whole name, without its ending
 * @returns at most 100 letters and 200 bytes of it
 */
function startOfName(name: string): string {
  const encoder = new TextEncoder();
  const letters = (name.match(letterWithItsMarks) ?? []).slice(0, mostLettersInName);
  let start = '';
  let bytes = 0;
  for (const letter of letters) {
    // Stop before the first letter that no longer fits.
    bytes += encoder.encode(letter).length;
    if (bytes > mostBytesInName) break;
    start += letter;
  }
  return start;
}

/**
 * The file's name: the title without accents, as board B29b shows it ("Les Miserables.epub").
 *
 * @param title - the book's title
 * @param chapterName - "Chapter 3" for a file with one chapter, else null
 * @param format - the file's ending
 * @returns the name with its ending
 */
export function classicFileName(
  title: string,
  chapterName: string | null,
  format: 'epub' | 'pdf',
): string {
  const words = chapterName === null ? title : `${title}, ${chapterName}`;
  // Only Latin letters lose their marks: in Hindi or Arabic the marks are part of the word.
  const withoutAccents = words
    .normalize('NFD')
    .replace(/(\p{Script=Latin})\p{Mark}+/gu, '$1')
    .normalize('NFC');
  const clean = withoutAccents.replace(lettersNotInFileNames, ' ').replace(/\s+/g, ' ').trim();
  // A cut can leave a space or a dot at the end, which Windows refuses.
  const short = startOfName(clean).replace(/[. ]+$/, '');
  return `${short === '' ? 'book' : short}.${format}`;
}
