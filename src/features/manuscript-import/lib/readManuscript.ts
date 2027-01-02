/**
 * Has a chosen file read in the background, with a time limit (story S1-E3-31).
 *
 * Who calls it: hooks/useManuscriptFile.ts. What it calls: manuscriptWorker.ts.
 */
import { fileEnding } from './fileKind';
import { MAXIMUM_FILE_BYTES, MAXIMUM_READING_MILLISECONDS } from './importLimits';
import type { ManuscriptAnswer } from './manuscriptFile';
import type { ManuscriptOrder } from './manuscriptWorker';

/** Starts a worker for one order and waits for its answer, the time limit or the signal. */
function askWorker(order: ManuscriptOrder, signal: AbortSignal): Promise<ManuscriptAnswer> {
  return new Promise((resolve, reject) => {
    signal.throwIfAborted();
    const worker = new Worker(new URL('./manuscriptWorker.ts', import.meta.url), {
      type: 'module',
    });
    /** Ends the worker, whatever it is doing, and tidies up. */
    const end = () => {
      worker.terminate();
      clearTimeout(timer);
      signal.removeEventListener('abort', stop);
    };
    const stop = () => {
      end();
      reject(new DOMException('The writer stopped the import.', 'AbortError'));
    };
    const finish = (answer: ManuscriptAnswer) => {
      end();
      resolve(answer);
    };
    // The page keeps the time, because a worker that is stuck can't stop itself.
    const timer = setTimeout(
      () => finish({ result: 'problem', problem: 'tooSlow' }),
      MAXIMUM_READING_MILLISECONDS,
    );
    signal.addEventListener('abort', stop, { once: true });
    // The PDF library greets whoever started the worker; only our own answers have a "result".
    worker.addEventListener('message', (event: MessageEvent<Partial<ManuscriptAnswer>>) => {
      if (event.data.result !== undefined) finish(event.data as ManuscriptAnswer);
    });
    // The worker ran out of memory, or its own file didn't load.
    worker.addEventListener('error', () => finish({ result: 'problem', problem: 'broken' }));
    // The bytes move to the worker instead of being copied.
    worker.postMessage(order, [order.bytes.buffer]);
  });
}

/**
 * Reads a file the writer chose.
 *
 * @param file - the file
 * @param languageCode - the story's language
 * @param signal - stops the reading when the writer presses Cancel or leaves
 * @returns its text, or which message to show
 * @throws an AbortError when the signal stops it
 */
export async function readManuscript(
  file: File,
  languageCode: string,
  signal: AbortSignal,
): Promise<ManuscriptAnswer> {
  // Step 1: the size, before a single byte is read.
  if (file.size > MAXIMUM_FILE_BYTES) return { result: 'problem', problem: 'tooBig' };
  if (file.size === 0) return { result: 'problem', problem: 'empty' };
  let bytes: Uint8Array<ArrayBuffer>;
  try {
    bytes = new Uint8Array(await file.arrayBuffer());
  } catch {
    // The file was moved or deleted since it was chosen, or a folder was dropped.
    return { result: 'problem', problem: 'broken' };
  }
  // Step 2: the worker does the rest.
  return askWorker({ bytes, ending: fileEnding(file.name), languageCode }, signal);
}
