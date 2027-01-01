/**
 * The background worker that reads a manuscript (story S1-E3-31; Sam's point 3).
 *
 * In a worker a broken or very large file can't freeze the page, and the page can stop it at any
 * moment. The file comes from the writer's own computer and is never sent anywhere.
 * Who calls it: readManuscript(), which starts one worker for each file. What it calls: fileKind.ts,
 * textFile.ts with textSections.ts and, only for a Word file, readWordFile.ts.
 */
import { manuscriptKind } from './fileKind';
import { ManuscriptProblem, nothingLeftOut, type ManuscriptAnswer } from './manuscriptFile';
import { readTextFile } from './textFile';
import { markdownSections, picturesIn, plainTextSections } from './textSections';

/** What the worker needs. */
export interface ManuscriptOrder {
  bytes: Uint8Array;
  /** The ending of the file's name (".docx"); the name itself stays on the page. */
  ending: string;
  /** The story's language, for text files from older programs. */
  languageCode: string;
}

/** Reads the file as the kind it really is. */
async function read({ bytes, ending, languageCode }: ManuscriptOrder): Promise<ManuscriptAnswer> {
  const kind = manuscriptKind(bytes, ending);
  if (kind === 'word') {
    const { readWordFile } = await import('./readWordFile');
    const { html, leftOut } = await readWordFile(bytes);
    return { result: 'read', manuscript: { form: 'html', html }, leftOut };
  }
  const text = readTextFile(bytes, languageCode);
  if (kind === 'markdown') {
    return {
      result: 'read',
      manuscript: { form: 'sections', sections: markdownSections(text) },
      leftOut: { ...nothingLeftOut, pictures: picturesIn(text) },
    };
  }
  return {
    result: 'read',
    manuscript: { form: 'sections', sections: plainTextSections(text) },
    leftOut: nothingLeftOut,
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
