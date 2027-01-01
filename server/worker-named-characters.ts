/**
 * Lets a background worker read names such as "&eacute;" in Markdown (story S1-E3-31).
 *
 * The Markdown reader looks these names up with a small package that has two forms. The one for
 * pages asks the page itself, and a worker has no page, so there it stops the whole worker. The
 * other form brings its own list. It is about 30 KB, so only workers get it and pages stay small.
 * Who calls it: vite.config.ts. What it calls: nothing.
 */
import { fileURLToPath, URL } from 'node:url';

import type { Plugin } from 'vite';

/** The package with the two forms. */
export const NAMED_CHARACTERS = 'decode-named-character-reference';

/** The form with its own list, which needs no page. */
export const namedCharactersWithList = fileURLToPath(
  new URL(`../node_modules/${NAMED_CHARACTERS}/index.js`, import.meta.url),
);

/**
 * The build step for workers.
 *
 * @returns a plugin that gives them the form with its own list
 */
export function workerNamedCharactersPlugin(): Plugin {
  return {
    name: 'worker-named-characters',
    enforce: 'pre',
    resolveId: (name) => (name === NAMED_CHARACTERS ? namedCharactersWithList : null),
  };
}
