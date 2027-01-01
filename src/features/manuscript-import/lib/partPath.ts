/**
 * Finds the part of a book that another part names (story S1-E3-32).
 *
 * Who calls it: readEpub.ts in the worker and pageFootnotes.ts on the page. What it calls: nothing.
 */

/**
 * The full name of a part that another one names.
 *
 * @param from - the part that names it ("OEBPS/content.opf")
 * @param link - the name as written there ("text/ch1.xhtml#start")
 * @returns its name in the zip file, without what follows "#"
 */
export function partPath(from: string, link: string): string {
  let name = link.split('#')[0] ?? '';
  try {
    name = decodeURIComponent(name);
  } catch {
    // A "%" that means itself: the name stays as it is.
  }
  const steps = name.startsWith('/') ? [] : from.split('/').slice(0, -1);
  for (const step of name.split('/')) {
    if (step === '..') steps.pop();
    else if (step !== '' && step !== '.') steps.push(step);
  }
  return steps.join('/');
}
