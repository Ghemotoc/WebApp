/**
 * entryPreloadsPlugin: keeps the app's first file small by not listing, again and again, the files
 * every page has already loaded (S1-E4-13, SPEED-3; Robert, 22 Dec 2026: "The site is very slow").
 *
 * Why: next to every page it loads on demand, Vite writes the list of files that page needs, so
 * the browser can fetch them together. The files of the app itself (React, the router and so on)
 * were in every one of those lists, though index.html loads them before any page can open. In the
 * first file alone that was about 15 KB of numbers nobody used.
 * What it changes: only those lists. Which files load, and when, stays the same, because a file
 * that is already here was never fetched twice.
 * Who calls it: vite.config.ts. What it calls: Vite's build.modulePreload.resolveDependencies.
 */
import type { Plugin } from 'vite';

/** The part of a built file this plugin reads (Rollup's OutputChunk). */
export interface PreloadedFile {
  type: string;
  fileName: string;
  isEntry?: boolean;
  /** The built files it imports at once. */
  imports?: string[];
}

/**
 * Every file that is loaded before any page opens: the app's entry and all it imports, however
 * deep.
 *
 * @param files - the build's output files
 * @returns their names
 */
export function filesOfTheEntry(files: PreloadedFile[]): Set<string> {
  const byName = new Map(files.map((file) => [file.fileName, file]));
  const waiting = files.filter((file) => file.isEntry === true).map((file) => file.fileName);
  const found = new Set<string>();
  while (waiting.length > 0) {
    const name = waiting.pop() ?? '';
    if (found.has(name)) continue;
    found.add(name);
    waiting.push(...(byName.get(name)?.imports ?? []));
  }
  return found;
}

/**
 * The Vite plugin (see the file header).
 *
 * @returns the plugin for Vite's plugin list; it does nothing on the dev server
 */
export function entryPreloadsPlugin(): Plugin {
  let alwaysLoaded = new Set<string>();
  return {
    name: 'entry-preloads',
    apply: 'build',
    // Step 1: hand Vite the rule. index.html's own list ("html") stays whole: it is what loads
    // these files in the first place.
    config: () => ({
      build: {
        modulePreload: {
          resolveDependencies: (_file, needed, { hostType }) =>
            hostType === 'html' ? needed : needed.filter((name) => !alwaysLoaded.has(name)),
        },
      },
    }),
    // Step 2: note the entry's files as soon as they have their names, before Vite writes the lists.
    generateBundle: {
      order: 'pre',
      handler(_options, bundle) {
        alwaysLoaded = filesOfTheEntry(Object.values(bundle));
      },
    },
  };
}
