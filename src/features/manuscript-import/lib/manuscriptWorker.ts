/**
 * The background worker that reads a manuscript (stories S1-E3-31 and S1-E3-32; Sam's point 3).
 *
 * In a worker a broken or very large file can't freeze the page, and the page can stop it at any
 * moment. The file comes from the writer's own computer and is never sent anywhere.
 * Who calls it: readManuscript(), which starts one worker for each file. What it calls: fileKind.ts,
 * textFile.ts with textSections.ts and, only for a file of that kind, readWordFile.ts,
 * readOpenDocument.ts, readEpub.ts, rtfText.ts or pdf/readPdf.ts.
 */
import { manuscriptKind } from './fileKind';
import { ManuscriptProblem, nothingLeftOut, type ManuscriptAnswer } from './manuscriptFile';
import { readTextFile } from './textFile';
import { markdownSections, picturesIn, plainTextSections } from './textSections';
import { zipKind } from './zipKind';

/** What the worker needs. */
export interface ManuscriptOrder {
  bytes: Uint8Array;
  /** The ending of the file's name (".docx"); the name itself stays on the page. */
  ending: string;
  /** The story's language, for text files from older programs. */
  languageCode: string;
}

/** What the worker answers when a file was read. */
type ReadAnswer = Extract<ManuscriptAnswer, { result: 'read' }>;

/** Reads a zip file: Word, OpenDocument or EPUB. Each reader loads only when it is needed. */
async function readZip(bytes: Uint8Array): Promise<ReadAnswer> {
  const { openZipParts } = await import('./zipParts');
  const zip = await openZipParts(bytes);
  const kind = await zipKind(zip);
  if (kind === 'epub') {
    const { readEpub } = await import('./readEpub');
    const book = await readEpub(zip);
    // The page counts the pictures while it reads the book's pages.
    return { result: 'read', manuscript: { form: 'pages', ...book }, leftOut: nothingLeftOut };
  }
  const { html, leftOut } =
    kind === 'word'
      ? await (await import('./readWordFile')).readWordFile(zip)
      : await (await import('./readOpenDocument')).readOpenDocument(zip);
  return { result: 'read', manuscript: { form: 'html', html }, leftOut };
}

/** Reads the file as the kind it really is. */
async function read({ bytes, ending, languageCode }: ManuscriptOrder): Promise<ReadAnswer> {
  const kind = manuscriptKind(bytes, ending);
  if (kind === 'pdf') {
    const { readPdf } = await import('./pdf/readPdf');
    const sections = await readPdf(bytes, languageCode);
    return { result: 'read', manuscript: { form: 'pdf', ...sections }, leftOut: nothingLeftOut };
  }
  if (kind === 'zip') return readZip(bytes);
  if (kind === 'rtf') {
    const { readRtf } = await import('./rtfText');
    const { html, leftOut } = readRtf(bytes, languageCode);
    return { result: 'read', manuscript: { form: 'html', html }, leftOut };
  }
  const text = readTextFile(bytes, languageCode, kind === 'webPage');
  if (kind === 'webPage') {
    const pages = [{ name: '', html: text, isAside: false }];
    return {
      result: 'read',
      manuscript: { form: 'pages', pages, styles: [] },
      leftOut: nothingLeftOut,
    };
  }
  const sections = kind === 'markdown' ? markdownSections(text) : plainTextSections(text);
  const pictures = kind === 'markdown' ? picturesIn(text) : 0;
  return {
    result: 'read',
    manuscript: { form: 'sections', sections },
    leftOut: { ...nothingLeftOut, pictures },
  };
}

/**
 * Reads a manuscript; every fault becomes a plain answer.
 *
 * @param order - the file's bytes, its ending and the story's language
 * @returns the text, or which message to show
 */
export async function readOrder(order: ManuscriptOrder): Promise<ManuscriptAnswer> {
  try {
    return await read(order);
  } catch (error) {
    // The fault's own words can quote the file, so only its kind leaves the worker.
    const problem = error instanceof ManuscriptProblem ? error.problem : 'broken';
    return { result: 'problem', problem };
  }
}

self.addEventListener('message', (event: MessageEvent<ManuscriptOrder>) => {
  void readOrder(event.data).then((answer) => self.postMessage(answer));
});
