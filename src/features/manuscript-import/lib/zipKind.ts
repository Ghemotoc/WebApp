/**
 * Tells Word, OpenDocument and EPUB files apart by the parts in them (story S1-E3-32; Sam's point 6:
 * the kind comes from the content, never from the name).
 *
 * Who calls it: manuscriptWorker.ts. What it calls: zipParts.ts.
 */
import { ManuscriptProblem } from './manuscriptFile';
import type { ZipParts } from './zipParts';

/** What a zip file with a manuscript can be. */
export type ZipKind = 'word' | 'openDocument' | 'epub';

/** The part that says what each other part is; only Word, Excel and PowerPoint files have it. */
export const WORD_CONTENTS = '[Content_Types].xml';

/** The part of an EPUB that says where its list of pages is. */
export const EPUB_START = 'META-INF/container.xml';

/**
 * Which kind of manuscript a zip file is, from the parts in it.
 *
 * @param zip - the opened file
 * @returns the kind
 * @throws ManuscriptProblem 'kind' for any other zip file, such as a Pages file
 */
export async function zipKind(zip: ZipParts): Promise<ZipKind> {
  if (zip.has(WORD_CONTENTS)) return 'word';
  if (zip.has(EPUB_START)) return 'epub';
  // An OpenDocument file names its kind in a part of its own; a spreadsheet has the same parts.
  const named = zip.has('mimetype') ? await zip.textOf('mimetype') : '';
  const isText = /^application\/vnd\.oasis\.opendocument\.text(?:-template)?\s*$/.test(named);
  if (isText && zip.has('content.xml')) return 'openDocument';
  throw new ManuscriptProblem('kind');
}
