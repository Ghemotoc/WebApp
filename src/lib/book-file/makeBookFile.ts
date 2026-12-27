/**
 * Orders a classic's file from the background worker (story S1-E5-31).
 *
 * Who calls it: src/features/classic-download/. What it calls: bookFileWorker.ts.
 */
import type { BookFileAnswer, BookFileOrder } from './bookFileWorker';

/**
 * Makes one file.
 *
 * @param order - the plan, the cover and the format
 * @param signal - stops the work at once when the reader presses Stop
 * @returns the file, or why there is none
 * @throws an AbortError when the signal stops it
 */
export function makeBookFile(order: BookFileOrder, signal: AbortSignal): Promise<BookFileAnswer> {
  return new Promise((resolve, reject) => {
    signal.throwIfAborted();
    const worker = new Worker(new URL('./bookFileWorker.ts', import.meta.url), { type: 'module' });
    const stop = () => {
      worker.terminate();
      reject(new DOMException('The reader stopped the download.', 'AbortError'));
    };
    // One order, one answer; then the worker is gone and its memory free.
    const finish = (answer: BookFileAnswer) => {
      signal.removeEventListener('abort', stop);
      worker.terminate();
      resolve(answer);
    };
    signal.addEventListener('abort', stop, { once: true });
    worker.addEventListener('message', (event: MessageEvent<BookFileAnswer>) => {
      finish(event.data);
    });
    // The worker's own file didn't load, for example because the connection dropped.
    worker.addEventListener('error', () => {
      finish({ result: 'failed' });
    });
    worker.postMessage(order);
  });
}
