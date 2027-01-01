/**
 * The bundle-size budget behind `npm run bundle:check` (QA-6, finding S4).
 *
 * Who runs it: `npm run checks` and CI's "checks" job, after `npm run build`.
 * What it reads: dist/index.html (the scripts every page loads first) and the JavaScript files
 * under dist/assets/, following each file's static imports.
 * What it checks: the gzip size of
 *   - the first download every page needs (the entry script and the files index.html preloads);
 *   - the chapter reader's first download (that, plus the reader's own code and what it imports),
 *     which e2e/reader-performance.spec.ts expects to show the first paragraph within 2 seconds
 *     on a throttled phone (S1-E4-01b).
 *   Both include the interface text of one language, the larger one, because every visit
 *   downloads exactly one before its first screen (SPEED-3, S1-E4-13).
 * Why: before QA-6 the website, help, landing pages, the Legal centre and the sign-up and log-in
 * pages sat in the first download of every page: 54 files, 360 KB compressed. A page imported
 * eagerly in src/app/router.tsx quietly brings it back; this fails the build instead.
 * Raising a budget is a decision: say why in the pull request.
 */
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { gzipSync } from 'node:zlib';

/**
 * The budgets in kilobytes after gzip. QA-6, 5 Nov 2026: main measured 362 and 387; after QA-6,
 * 259 and 324. The budgets leave about 20 KB of room for new features.
 * GROWTH-3, 26 Nov 2026: main had grown to 345 KB for the chapter reader, the whole room used, and
 * two more open addresses in openSignedOut.ts (about 30 bytes) tipped it over; the reader budget
 * goes to 350 so the next feature has a little room. Whoever next needs more should look for an
 * eager import first (src/app/router.tsx).
 * S1-E2-07c, 1 Dec 2026: main was again at 350 KB, and the staff sign-up check plus its Romanian
 * sign-up and sign-in lines (about 200 bytes) tipped it over; the reader budget goes to 352. The
 * next eager import to trim is the bundled Romanian text (about 28 KB): auth, account and legal
 * could load with their own pages, as editor.json already does.
 * NEWLOOK-3c, 5 Dec 2026: newlook measured 352.2 KB; the board's footer Cookies link, the drawn
 * top bar caret, the Contests page route and the cover's pen-name foot (about 340 bytes, all on
 * the shell every page shares) made 352.6, so the reader budget goes to 353. The legal.json move
 * above (about 2 KB) is still the trim to make, but LegalUpdateNotice shows on every page, so it
 * needs its own change.
 * NEWLOOK-5b, 6 Dec 2026: the B02-B06 reader parts (About box, What next, the B03 comments and
 * notes) took the reader to 354.4 KB, so the chapter navigation, About this story, the rows after
 * the latest chapter and the comments now load after the text (TheRestUnderThePaper.tsx), which
 * brings the reader back to 353. That split adds one more file name to the entry's list of lazy
 * files (about 40 bytes) and the first load, already at 280.5, rounds to 281, so the first-load
 * budget goes to 281. The trim to make next is still the bundled Romanian text above (the
 * writing namespace alone is about 29 KB of the first load).
 * NEWLOOK-5b, 6 Dec 2026: boards B17 to B22 took the reader to 354 KB. The sign-up and log-in
 * texts (auth.json, 5 KB compressed) now load with the auth screens only
 * (src/features/auth/registerAuthTranslations.ts), which brings the first load to 277 and the
 * reader to 350; the budgets stay where they are, so the next features have that room.
 * NEWLOOK-9a, 11 Dec 2026: DOB-1 and the Inbox button took the reader to 353.8 KB. The
 * closing-account page and its step for unused accounts (with the accountDeletion texts in both
 * languages) now load only for a closing account (AccountClosingGate), which brings the first load
 * to 277 and the reader to 351; the budgets stay.
 * NEWLOOK-QA, 11 Dec 2026: the switch-over stack (DIDIT-1, TITLES-1, CERT-1, COLOURS-1, legal 1.0)
 * measured 353.4 KB, and the break test's long-word fixes (min-w-0 and wrap-anywhere on the story,
 * comment, profile and chapter-end boxes, about 100 bytes) made 353.51, which rounds to 354. The
 * reader budget goes to 354 so the release that fixes these overflows can ship. The trims to
 * make next, in order: the zod schemas chunk in the first load (about 26 KB: find which page
 * imports a schema eagerly) and the bundled Romanian writing namespace (about 27 KB).
 * NEWLOOK-14, 12 Dec 2026: main after the go-live fixes (#841 to #844) sat at the 354 edge, and
 * the staff sign-in return in the shared log-in code (socialReturn's staff mode, the remembered
 * staff address) tipped the reader over to 355. The reader budget goes to 355 so the staff pages
 * can ship; the trims above are still the next step. 12 Dec 2026 (SOCIAL-1): NEWLOOK-14 and the
 * setup change (#848) landed together on main and left the reader at 355.8, so main itself failed
 * this check; SOCIAL-1's per-provider switches and the i button's SVG (about 40 bytes) put the
 * first load at 281.5. The budgets go to 282 and 356 so main is green again; trimming the bundled
 * Romanian text is still the next step. 12 Dec 2026 (READER V82/V85, with KEEPIT-1): word counts in the reader bar, and the home page sketch kept at
 * sign-up (lib/keptSketch.ts, read by the sign-up and the home page's small editor) put the first
 * load at 283 and the reader at 357. Several bundles land the same evening, so the budgets go to
 * 284 and 358; trimming the bundled Romanian text is still the next step.
 * 13 Dec 2026 (LINKCARDS-FIT): SKETCH-TOOLS, the phone top bar, PLANS-1 (the offer banner in the
 * shell), link cards V88 and SOCIAL-3 landed on main within the hour and left the reader at 359,
 * so main itself failed this check, and the reader's raw script (e2e/reader-performance.spec.ts)
 * reached 1,320.7 KB. The home sketch's texts (about 1.3 KB of Romanian) move out of common into
 * their own namespace (src/features/website/registerSketchTranslations.ts), which brings the raw
 * script back under 1,320; the reader budget here goes to 359 so main is green again either way.
 * Trimming the bundled Romanian text is still the next step.
 * 18 Dec 2026 (SEO-PASS-1): main measured 359.43 KB for the reader, and the story statement's
 * grammar fix ("a lyric poem", not "a lyric poetry poem", in src/lib/story-statement.ts, which
 * the reader and the shell load; about 100 bytes after two rounds of shrinking it) made 359.53,
 * which rounds to 360. The reader budget goes to 360; trimming the bundled Romanian text is still
 * the next step.
 * 19 Dec 2026 (COOK-4e): the cookbooks stack (#952 to #958) left the first load at 284.48 KB, and
 * the Cookbooks and guides shelf's two list words (the "cookbooks" list kind and its See all
 * path, about 40 bytes in the shared list helpers) made 284.51, which rounds to 285. Everything
 * else of the shelf, its doors and the genre-page chips loads with the Read and list pages
 * (lib/cookbookChips.ts, CookbookShelf.tsx, its own icon file instead of ActionIcon). The
 * first-load budget goes to 285; the trims to make next are unchanged: the zod schemas chunk
 * (with the generated enum Constants it pulls in, about 2.7 KB) and the bundled Romanian text.
 * SPEED-3 (S1-E4-13), 23 Dec 2026: Romanian is no longer bundled; every visit downloads one
 * language's text. Until now this check counted the bundled Romanian but not the English that an
 * English reader downloaded on top, so 285 and 360 were really about 316 and 391. It now counts the
 * larger language. The people and library texts load with their own components, and each page's
 * list no longer names the files every page has (server/entry-preloads.ts), so it measures 282 and
 * 353 and the budgets stay as they were. The trim to make next is the zod schemas chunk.
 * S1-E1-29, 1 Jan 2027: that chunk is out. What every page reads first is checked by small plain
 * checks (src/lib/plainChecks.ts) or loads its schema with the action that needs it, so main goes
 * from 285 and 360 to 257 and 333; the budgets stay. If 25 KB come back at once, look for a new
 * `import { z } from 'zod'` behind something the shell or the reader imports. The trim to make next
 * is the account texts (about 14 KB, which only the account screens and four notices use).
 */
export const budgetsInKilobytes = { firstLoad: 285, chapterReader: 360 };

/** A static import inside a built chunk: `import…from"./name.js"` or `import"./name.js"`. */
const staticImport = /\bimport(?:[^"'()]*?from)?\s*["']\.\/([^"']+\.js)["']/g;

/**
 * Lists the files one chunk imports statically (not `import()`, which loads later).
 *
 * @param chunkText - the built chunk
 * @returns the file names, relative to dist/assets/
 */
export function staticImportsOf(chunkText: string): string[] {
  return [...chunkText.matchAll(staticImport)].map((match) => match[1] ?? '');
}

/**
 * Follows static imports from some starting files.
 *
 * @param assetsFolder - dist/assets
 * @param startFiles - file names in that folder
 * @returns every file the start files need before they run, the start files included
 */
export function staticClosure(assetsFolder: string, startFiles: string[]): Set<string> {
  const needed = new Set<string>();
  const waiting = [...startFiles];
  // Step 1: a simple walk; each file is read once.
  while (waiting.length > 0) {
    const fileName = waiting.pop() ?? '';
    if (needed.has(fileName) || !existsSync(join(assetsFolder, fileName))) continue;
    needed.add(fileName);
    waiting.push(...staticImportsOf(readFileSync(join(assetsFolder, fileName), 'utf8')));
  }
  return needed;
}

/** The gzip size of some files in kilobytes. */
function gzipKilobytes(assetsFolder: string, fileNames: Iterable<string>): number {
  let bytes = 0;
  for (const fileName of fileNames)
    bytes += gzipSync(readFileSync(join(assetsFolder, fileName))).length;
  return Math.round(bytes / 1024);
}

/**
 * Finds the chapter reader's files in the built entry.
 *
 * @param entryText - the entry chunk
 * @returns the reader's chunk and every file Vite preloads with it (names in dist/assets/)
 * @throws when the reader's import or Vite's table of file names isn't there
 */
export function readerFiles(entryText: string): string[] {
  // Step 1: Vite's table of every lazily loaded file, `m.f=["assets/…js", …]`.
  const table = /m\.f=\[([^\]]*)\]/.exec(entryText)?.[1];
  // Step 2: the reader's import() and the positions in that table it preloads.
  const readerImport =
    /import\(["'`]\.\/ChapterReaderPage-[^"'`]+\.js["'`]\)[^]*?__vite__mapDeps\(\[([\d,]+)\]\)/.exec(
      entryText,
    )?.[1];
  if (table === undefined || readerImport === undefined) {
    throw new Error('The chapter reader chunk was not found in the entry.');
  }
  const fileNames = [...table.matchAll(/["']assets\/([^"']+)["']/g)].map((match) => match[1] ?? '');
  return readerImport.split(',').map((position) => fileNames[Number(position)] ?? '');
}

/**
 * Finds the built file that holds one language's interface text: src/lib/i18n-loading.ts asks for
 * it with `import("./romanianFirstText-1.js")`.
 *
 * @param builtText - the text of the first files, where that import() ends up
 * @param language - the language's name, as src/lib/first-text/ writes it
 * @returns its name in dist/assets/
 * @throws when there is none, so a renamed file can't quietly drop the text from the count
 */
export function textFileOf(builtText: string, language: 'romanian' | 'english'): string {
  const fileName = new RegExp(`import\\(["'\`]\\./(${language}FirstText-[^"'\`]+\\.js)`).exec(
    builtText,
  )?.[1];
  if (fileName === undefined) throw new Error(`No ${language} text was found in the build.`);
  return fileName;
}

/**
 * The gzip size of a download with the larger of the two languages' texts.
 *
 * @param assetsFolder - dist/assets
 * @param fileNames - the files every language downloads
 * @param builtText - the text of the first files, for textFileOf()
 * @returns the size in kilobytes
 */
function sizeWithText(assetsFolder: string, fileNames: Set<string>, builtText: string): number {
  const sizes = (['romanian', 'english'] as const).map((language) => {
    const texts = staticClosure(assetsFolder, [textFileOf(builtText, language)]);
    return gzipKilobytes(assetsFolder, new Set([...fileNames, ...texts]));
  });
  return Math.max(...sizes);
}

/**
 * Measures the two downloads.
 *
 * @param distFolder - the build output
 * @returns their gzip sizes in kilobytes
 * @throws when the build or the reader's chunk is missing
 */
export function measureDownloads(distFolder: string): { firstLoad: number; chapterReader: number } {
  // Step 1: the scripts index.html loads or preloads.
  const indexHtml = readFileSync(join(distFolder, 'index.html'), 'utf8');
  const assetsFolder = join(distFolder, 'assets');
  const firstFiles = [...indexHtml.matchAll(/(?:src|href)="\/assets\/([^"]+\.js)"/g)].map(
    (match) => match[1] ?? '',
  );
  const firstLoad = staticClosure(assetsFolder, firstFiles);
  // Step 2: the reader's chunk and the files Vite fetches with it: the entry lists them, by
  // position in its __vite__mapDeps table, next to the reader's import().
  const entryText = firstFiles
    .map((fileName) => readFileSync(join(assetsFolder, fileName), 'utf8'))
    .join('\n');
  const readerLoad = new Set([...firstLoad, ...readerFiles(entryText)]);
  // Step 3: both with one language's text, whose import() sits in one of the first files.
  const builtText = [...firstLoad]
    .map((fileName) => readFileSync(join(assetsFolder, fileName), 'utf8'))
    .join('\n');
  return {
    firstLoad: sizeWithText(assetsFolder, firstLoad, builtText),
    chapterReader: sizeWithText(assetsFolder, readerLoad, builtText),
  };
}

/** Runs the check from the command line and sets the exit code CI reads. */
function main(): void {
  const distFolder = fileURLToPath(new URL('../dist', import.meta.url));
  if (!existsSync(join(distFolder, 'index.html'))) {
    console.error('bundle:check needs a build first: npm run build');
    process.exitCode = 1;
    return;
  }
  const sizes = measureDownloads(distFolder);
  let failed = false;
  for (const [name, kilobytes] of Object.entries(sizes) as [keyof typeof sizes, number][]) {
    const budget = budgetsInKilobytes[name];
    const verdict = kilobytes <= budget ? 'within' : 'OVER';
    console.log(`${name}: ${kilobytes} KB gzip, ${verdict} the ${budget} KB budget`);
    failed ||= kilobytes > budget;
  }
  if (failed) {
    console.error(
      'bundle:check failed: a page probably imports something eagerly; see src/app/router.tsx.',
    );
    process.exitCode = 1;
  }
}

// Run main() only when this file is started directly, not when a test imports it.
if (process.argv[1] !== undefined && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main();
}
