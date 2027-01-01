/**
 * Orders the places of a cast from the background worker, and keeps the answers (story
 * S1-E17-39).
 *
 * The same cast at the same width always gets the same places, so an answer is kept for as long as
 * the tab is open: coming back to the map, or turning a tablet back, draws it at once.
 * Where no worker can run (an old browser, a test, or the worker's file didn't load), the page
 * works it out itself: slower, but the map still shows.
 * Who calls it: useCastLayout. What it calls: castLayoutWorker.ts, or castLayout.ts itself.
 */
import type { CastLayout, LayoutOrder } from './castLayout';

/** The answers kept, by their order written as text. The oldest leaves first. */
const keptLayouts = new Map<string, CastLayout>();
/** How many answers are kept: enough for a few stories at a few widths. */
const mostKept = 20;

/** Keeps an answer, and drops the oldest when there are too many. */
function keep(key: string, layout: CastLayout): void {
  keptLayouts.set(key, layout);
  const oldest = keptLayouts.keys().next().value;
  if (keptLayouts.size > mostKept && oldest !== undefined) keptLayouts.delete(oldest);
}

/** Works the places out on the page itself. */
async function layoutOnThePage(order: LayoutOrder): Promise<CastLayout> {
  const { layoutCast } = await import('./castLayout');
  return layoutCast(order);
}

/** Works the places out in a worker that is gone after its one answer. */
function layoutInWorker(order: LayoutOrder, signal: AbortSignal): Promise<CastLayout> {
  return new Promise((resolve, reject) => {
    const worker = new Worker(new URL('./castLayoutWorker.ts', import.meta.url), {
      type: 'module',
    });
    // The page asked for another map, or the reader left: stop the work.
    signal.addEventListener('abort', () => worker.terminate(), { once: true });
    worker.addEventListener('message', (event: MessageEvent<CastLayout>) => {
      worker.terminate();
      resolve(event.data);
    });
    worker.addEventListener('error', () => {
      worker.terminate();
      reject(new Error('The worker for the relationship map did not run.'));
    });
    worker.postMessage(order);
  });
}

/**
 * The places kept from before, if there are any.
 *
 * @param order - the cast, the lines and the width
 * @returns the places, or null when they still have to be worked out
 */
export function keptCastLayout(order: LayoutOrder): CastLayout | null {
  return keptLayouts.get(JSON.stringify(order)) ?? null;
}

/**
 * Finds the places of a cast.
 *
 * @param order - the cast, the lines and the width
 * @param signal - stops the work; the promise then never answers
 * @returns the places
 */
export async function makeCastLayout(order: LayoutOrder, signal: AbortSignal): Promise<CastLayout> {
  const layout =
    typeof Worker === 'undefined'
      ? await layoutOnThePage(order)
      : await layoutInWorker(order, signal).catch(() => layoutOnThePage(order));
  keep(JSON.stringify(order), layout);
  return layout;
}
