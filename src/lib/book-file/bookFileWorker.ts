/**
 * The background worker that makes a classic's file (story S1-E5-31).
 *
 * A long PDF takes many seconds of steady work. In a worker the page stays alive meanwhile: the bar
 * moves, and Stop stops at once. EPUB files go the same way, so there is one path.
 * Who calls it: makeBookFile(), which starts one worker for each file. What it calls: planForPdf(),
 * bookFileToPdf() and bookFileToEpub(), each loaded only when its format is asked for.
 */
import type { BookCoverPicture, BookFilePlan } from './bookFileTypes';

/** The two files a reader can ask for. */
export type BookFileFormat = 'epub' | 'pdf';

/** What the worker needs. */
export interface BookFileOrder {
  plan: BookFilePlan;
  cover: BookCoverPicture;
  format: BookFileFormat;
}

/** What it sends back: the file, or why there is none. */
export type BookFileAnswer =
  | { result: 'made'; file: Uint8Array<ArrayBuffer> }
  /** The PDF can't show a letter of the book, or the book is too long for one. */
  | { result: 'noPdf'; reason: 'letters' | 'length' }
  | { result: 'failed' };

/** Makes the PDF, after checking that the book can be one. */
async function makePdf(order: BookFileOrder): Promise<BookFileAnswer> {
  const [{ planForPdf }, { bookFileToPdf }] = await Promise.all([
    import('./pdf/planForPdf'),
    import('./pdf/bookFileToPdf'),
  ]);
  const answer = planForPdf(order.plan);
  if (!answer.canBePdf) return { result: 'noPdf', reason: answer.reason };
  return { result: 'made', file: new Uint8Array(await bookFileToPdf(answer.pdf, order.cover)) };
}

/** Makes the EPUB. */
async function makeEpub(order: BookFileOrder): Promise<BookFileAnswer> {
  const { bookFileToEpub } = await import('./bookFileToEpub');
  return { result: 'made', file: new Uint8Array(await bookFileToEpub(order.plan, order.cover)) };
}

/** Makes the file that was ordered; any fault becomes the plain answer "failed". */
async function answerOrder(order: BookFileOrder): Promise<BookFileAnswer> {
  try {
    return await (order.format === 'pdf' ? makePdf(order) : makeEpub(order));
  } catch {
    // The reader sees "No file was saved" and Try again; the reason would mean nothing to them.
    return { result: 'failed' };
  }
}

self.addEventListener('message', (event: MessageEvent<BookFileOrder>) => {
  void answerOrder(event.data).then((answer) => {
    // The file's bytes are handed over, not copied.
    const handedOver = answer.result === 'made' ? [answer.file.buffer] : [];
    self.postMessage(answer, { transfer: handedOver });
  });
});
