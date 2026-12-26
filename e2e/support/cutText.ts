/**
 * cutText: finds text the page cuts or clips and checks a screen reader still gets all of it
 * (NEWLOOK-QA; Robert's size and fit rules, 11 Dec 2026: "a word cut with '…' keeps its full text
 * for screen readers", and "Checks the builder runs", item 4: "any element that hides overflow and
 * has more content than room fails, unless it is a planned cut with '…' and a full-text name").
 *
 * The four kinds of cut it finds, inside the page:
 * - ellipsis: `text-overflow: ellipsis` (Tailwind `truncate`) with more text than room;
 * - line clamp: `-webkit-line-clamp` (Tailwind `line-clamp-2`) with more lines than it shows;
 * - typed: visible text of 24 characters or more that ends in "…" because code cut it, so the
 *   page no longer holds it (a short label such as "Saving…" is a state, not a cut);
 * - clipped: text in a box that hides its overflow and has more text than room, with no "…" at
 *   all. That is never a planned cut, so it always fails.
 * For the first three it reads what a screen reader hears from the nearest link, button, heading
 * or labelled element around the text (Playwright's aria snapshot, the browser's own accessibility
 * tree) and checks the full text is in it; for a typed cut, that the name is longer than the
 * visible words and starts with them.
 * What it leaves out: text hidden from screen readers (aria-hidden: its name comes from elsewhere),
 * screen reader only text (1 px boxes), fields (their value is not page text) and the reader's
 * story text (data-story-text).
 * Who uses it: e2e/size-and-fit.spec.ts through expectCutTextKeepsFullName().
 * What it calls: page.evaluate to find and mark the cuts, then locator.ariaSnapshot().
 */
import { expect, type Page } from '@playwright/test';

/** The attribute that marks a cut while it is checked; removed afterwards. */
const cutMarker = 'data-fit-cut';
/** The attribute that marks the element whose accessible name carries the cut text. */
const nameMarker = 'data-fit-name';

/** One cut the page found. */
interface FoundCut {
  index: number;
  kind: 'ellipsis' | 'line clamp' | 'typed' | 'clipped';
  /** The element's full text (for a typed cut: the visible words without the "…"). */
  text: string;
  element: string;
}

/** Text cut in code is at least this long before its "…"; shorter ones are states. */
const shortestTypedCut = 24;

/** At most this many cuts are checked on one page, so a broken page still reports quickly. */
const mostCutsChecked = 60;

/**
 * Finds the cuts on screen now and marks each with its index, and the element that names it.
 *
 * @param page - a page, loaded and settled
 * @returns the cuts found, in page order
 */
async function markCuts(page: Page): Promise<FoundCut[]> {
  return page.evaluate(
    ({ cutAttribute, nameAttribute, most, shortest }) => {
      const found: FoundCut[] = [];
      const normalise = (text: string) => text.replace(/\s+/g, ' ').trim();

      /** True when the element holds words of its own, not only through its children. */
      function hasOwnText(element: Element): boolean {
        return Array.from(element.childNodes).some(
          (node) => node.nodeType === Node.TEXT_NODE && normalise(node.textContent ?? '') !== '',
        );
      }

      /** True for elements the check leaves out (see the file header). */
      function isLeftOut(element: Element): boolean {
        if (element.closest('[aria-hidden="true"], [data-story-text], svg') !== null) return true;
        if (element.matches('input, textarea, select, option')) return true;
        if (!element.checkVisibility({ opacityProperty: true, visibilityProperty: true })) {
          return true;
        }
        const box = element.getBoundingClientRect();
        return box.width <= 1 || box.height <= 1 || element.classList.contains('sr-only');
      }

      /** Says whether the browser draws a planned cut ("…" at the end of a line or a clamp). */
      function plannedCut(element: Element, style: CSSStyleDeclaration): FoundCut['kind'] | null {
        const widerThanBox = element.scrollWidth > element.clientWidth + 1;
        const tallerThanBox = element.scrollHeight > element.clientHeight + 2;
        if (style.textOverflow === 'ellipsis' && widerThanBox) return 'ellipsis';
        const clamp = style.webkitLineClamp;
        return clamp !== 'none' && clamp !== '' && tallerThanBox ? 'line clamp' : null;
      }

      /** True when a box hides its overflow and has more than it can show. */
      function isClipped(element: Element, style: CSSStyleDeclaration): boolean {
        const clips = (value: string) => value === 'hidden' || value === 'clip';
        if (!clips(style.overflowX) && !clips(style.overflowY)) return false;
        const widerThanBox = element.scrollWidth > element.clientWidth + 1;
        return widerThanBox || element.scrollHeight > element.clientHeight + 2;
      }

      /** Says which kind of cut an element shows, or null when all its text fits. */
      function kindOfCut(element: Element): FoundCut['kind'] | null {
        const style = getComputedStyle(element);
        const planned = plannedCut(element, style);
        if (planned !== null) return planned;
        // The last two kinds are about the element's own words, not its children's.
        if (!hasOwnText(element)) return null;
        // A short label that ends in "…" ("Saving…") is a state, not a cut: only text of at
        // least shortestTypedCut characters before the "…" counts as cut in code.
        const ownText = normalise(element.textContent ?? '');
        if (ownText.endsWith('…') && ownText.length > shortest) return 'typed';
        return isClipped(element, style) ? 'clipped' : null;
      }

      /** The nearest element whose accessible name carries the text: the element if none. */
      function nameOwner(element: Element): Element {
        const namedSelector =
          'a[href], button, [role="button"], [role="link"], [role="tab"], h1, h2, h3, h4, h5, h6, [role="heading"], [aria-label], [aria-labelledby]';
        // A landmark or group with a label ("Chapter" on a nav) names the area, not the words
        // inside it: a screen reader still reads those words on their own, so skip past it.
        const areaSelector =
          'nav, section, aside, main, form, header, footer, dialog, ul, ol, [role="region"], [role="navigation"], [role="group"], [role="list"], [role="dialog"], [role="toolbar"], [role="tablist"], [role="menu"]';
        let candidate = element.closest(namedSelector);
        while (candidate !== null && candidate.matches(areaSelector)) {
          candidate = candidate.parentElement?.closest(namedSelector) ?? null;
        }
        return candidate ?? element;
      }

      // Walk the page once and mark every cut, up to the limit.
      for (const element of Array.from(document.body.querySelectorAll('*'))) {
        if (found.length >= most || isLeftOut(element)) continue;
        const kind = kindOfCut(element);
        if (kind === null) continue;
        const fullText = normalise(element.textContent ?? '');
        const text = kind === 'typed' ? fullText.slice(0, -1).trim() : fullText;
        if (text === '') continue;
        const index = found.length;
        element.setAttribute(cutAttribute, String(index));
        // One link may name several cuts (a card's title and its writer), so the indexes add up.
        const owner = nameOwner(element);
        const earlier = owner.getAttribute(nameAttribute);
        owner.setAttribute(nameAttribute, earlier === null ? String(index) : `${earlier} ${index}`);
        const description = `${element.tagName.toLowerCase()}.${String(element.getAttribute('class') ?? '').slice(0, 60)}`;
        found.push({ index, kind, text, element: description });
      }
      return found;
    },
    {
      cutAttribute: cutMarker,
      nameAttribute: nameMarker,
      most: mostCutsChecked,
      shortest: shortestTypedCut,
    },
  );
}

/**
 * Joins the words of an aria snapshot in reading order, without the roles before them:
 * "- text: A keeper of a", "- mark: lighthouse" and "- text: counts" give
 * "A keeper of a lighthouse counts".
 *
 * @param snapshot - the aria snapshot of a piece of plain text
 * @returns the words a screen reader reads, one after the other
 */
function wordsInReadingOrder(snapshot: string): string {
  return snapshot
    .split('\n')
    .map((line) => line.replace(/^\s*- [a-z]+: ("?)(.*)\1$/, '$2'))
    .join(' ');
}

/**
 * Reads what a screen reader hears for the element that names a cut: the first line of its aria
 * snapshot ("- link \"Full title\"" or "- paragraph: Full text"), with escapes and spaces tidied.
 * Plain text with no link, button or heading around it has no name: a screen reader reads its
 * pieces one after the other, so a searched word marked in the middle gives several lines and
 * they all count (a search result's blurb, S1-E5-17).
 *
 * @param page - the page
 * @param index - the cut's index
 * @returns the line, or an empty string when the element has no snapshot
 */
async function heardName(page: Page, index: number): Promise<string> {
  const owner = page.locator(`[${nameMarker}~="${index}"]`).first();
  const snapshot = await owner.ariaSnapshot().catch(() => '');
  // The cut names itself only when nothing with a name holds it (nameOwner above).
  const isPlainText = (await owner.getAttribute(cutMarker)) === String(index);
  const isNamed = /^- [a-z]+ "/.test(snapshot);
  const heard =
    isPlainText && !isNamed ? wordsInReadingOrder(snapshot) : (snapshot.split('\n')[0] ?? '');
  return heard.replace(/\\"/g, '"').replace(/\s+/g, ' ');
}

/**
 * Says what is wrong with one cut, if anything.
 *
 * @param cut - the cut found in the page
 * @param heard - what a screen reader hears for it
 * @returns a line for the report, or null when the full text is kept
 */
function problemWith(cut: FoundCut, heard: string): string | null {
  if (cut.kind === 'clipped')
    return `clipped with no "…": ${cut.element} "${cut.text.slice(0, 60)}"`;
  if (cut.kind === 'typed') {
    const keepsMore = heard.includes(cut.text) && heard.replace(cut.text, '').trim().length > 0;
    return keepsMore ? null : `cut in code to "${cut.text.slice(0, 60)}…", name is ${heard}`;
  }
  // Spaces don't count: a marked word right before a comma is read as two pieces.
  const withoutSpaces = (text: string) => text.replace(/\s/g, '');
  return withoutSpaces(heard).includes(withoutSpaces(cut.text))
    ? null
    : `${cut.kind} on ${cut.element}: the name ${heard.slice(0, 80)} lacks "${cut.text.slice(0, 60)}"`;
}

/**
 * Lists every cut whose full text a screen reader can't get, and every clipped text.
 *
 * @param page - a page, loaded and settled
 * @returns one line per problem, empty when every cut keeps its full text
 */
export async function findCutTextProblems(page: Page): Promise<string[]> {
  const cuts = await markCuts(page);
  const problems: string[] = [];
  for (const cut of cuts) {
    const problem = problemWith(cut, await heardName(page, cut.index));
    if (problem !== null) problems.push(problem);
  }
  // Leave the page as it was, so a later check or screenshot sees no extra attributes.
  await page.evaluate(
    ([cutAttribute, nameAttribute]) => {
      for (const element of Array.from(
        document.querySelectorAll(`[${cutAttribute}], [${nameAttribute}]`),
      )) {
        element.removeAttribute(cutAttribute);
        element.removeAttribute(nameAttribute);
      }
    },
    [cutMarker, nameMarker] as const,
  );
  return problems;
}

/**
 * Fails the test when cut text loses its full text for screen readers, or text is clipped.
 *
 * @param page - a page, loaded and settled
 * @param where - what the report calls the view, for example "/library at 320 px"
 */
export async function expectCutTextKeepsFullName(page: Page, where: string): Promise<void> {
  const problems = await findCutTextProblems(page);
  expect(problems, `cut or clipped text on ${where}`).toEqual([]);
}
