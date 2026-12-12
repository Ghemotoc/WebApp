/**
 * The raw-HTML guard for the screens (post-go-live audit, ethical hacker lens; Robert, 11 Dec 2026,
 * 22:05 UTC; CLAUDE.md rule 8).
 *
 * Member text (stories, comments, bios, forum posts) is a Markdown subset that React draws as
 * elements, so a stored script can never run. The one way around that is React's raw-HTML escape
 * hatch, or writing to innerHTML or outerHTML by hand. This test reads every TypeScript and TSX
 * file under src/ and fails the build if any of them comes back, test files and the explained
 * allow-list excepted.
 * Who runs it: Vitest (`npm test`), in CI on every pull request. The database half is
 * supabase/tests/database/508-audit-hacker.test.sql (HTML refused when text is saved).
 */
import { describe, expect, it } from 'vitest';

/** Every source file under src/, as text, loaded by Vite. */
const sourceFiles = import.meta.glob<string>('/src/**/*.{ts,tsx}', {
  eager: true,
  query: '?raw',
  import: 'default',
});

/** Code that would draw a string as HTML, built from parts so this file doesn't match itself. */
const rawHtmlPatterns: RegExp[] = [
  new RegExp('dangerously' + 'SetInnerHTML'),
  new RegExp('\\.(inner|outer)HTML\\s*='),
  new RegExp('insertAdjacent' + 'HTML\\('),
];

/**
 * Files allowed to touch innerHTML, each with the reason. Keep this list short and explained.
 * - pasteCleaning.ts tidies pasted Word or Docs HTML inside a document made by DOMParser, which
 *   never runs scripts or loads anything; the result becomes Markdown, and the database refuses
 *   any HTML left in a chapter when it is saved (check_chapter_text()).
 */
const allowedFiles = new Set<string>(['/src/features/writing/lib/pasteCleaning.ts']);

/**
 * Lists the source files that draw raw HTML.
 * Returns the paths, sorted; an empty list means the screens are safe.
 */
function filesThatDrawRawHtml(): string[] {
  const offenders: string[] = [];
  for (const [path, text] of Object.entries(sourceFiles)) {
    // Step 1: test files may build HTML on purpose (fixtures), so they are left out.
    if (/\.test\.tsx?$/.test(path) || allowedFiles.has(path)) {
      continue;
    }
    // Step 2: any one pattern is enough to flag the file.
    if (rawHtmlPatterns.some((pattern) => pattern.test(text))) {
      offenders.push(path);
    }
  }
  return offenders.sort();
}

describe('no raw HTML in the screens', () => {
  it('no source file draws a string as HTML, so stored text can never run as a script', () => {
    expect(filesThatDrawRawHtml()).toEqual([]);
  });
});
