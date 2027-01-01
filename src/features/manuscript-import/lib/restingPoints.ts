/**
 * Lets the page breathe while a long manuscript is cleaned (story S1-E3-32).
 *
 * The cleaning needs the page's own HTML parser, so it can't run in the worker. Between two chapters
 * the page gets a moment to draw, to scroll and to hear "Cancel".
 * Who calls it: hooks/useManuscriptFile.ts and manuscriptSections.ts.
 */

/** Longest stretch of work without a rest; people notice a page that stands still for longer. */
const LONGEST_STRETCH_MILLISECONDS = 50;

/** Waits for the page's next free moment, when the last rest was long enough ago. */
export type Rest = () => Promise<void>;

/**
 * Makes the function to call between two pieces of work.
 *
 * @param signal - the writer's Cancel button
 * @returns rest(), which throws an AbortError once Cancel was pressed
 */
export function restingPoints(signal: AbortSignal): Rest {
  let lastRest = performance.now();
  return async () => {
    if (performance.now() - lastRest < LONGEST_STRETCH_MILLISECONDS) return;
    await new Promise((resolve) => setTimeout(resolve));
    signal.throwIfAborted();
    lastRest = performance.now();
  };
}
