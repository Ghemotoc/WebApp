/**
 * Reads from a web page's own style sheets what is bold, italic or hidden (story S1-E3-32).
 *
 * Books and Google Docs pages seldom write <i>. They write <span class="c3"> and say elsewhere that
 * c3 is italic. Only rules for one class are read, and only these three things. The sheet is read as
 * text: it is never given to the browser, so nothing it names is loaded.
 * Who calls it: pagesHtml.ts. What it calls: nothing.
 */

/** What a class or an element says; undefined when it says nothing. */
export interface PageLook {
  isBold?: boolean;
  isItalic?: boolean;
  isHidden?: boolean;
}

/** The looks of a book's classes, by ".name" or "tag.name". */
export type ClassLooks = Map<string, PageLook>;

/** A rule for one class, with or without its tag. */
const ONE_CLASS = /^[a-z0-9]*\.[\w-]+$/i;

/** The blocks of a sheet that count on a screen; others are for one kind of reader only. */
const SCREEN_BLOCK = /^@media\s+(?:only\s+)?(?:screen|all)\b/i;

/**
 * What some CSS says about a text.
 *
 * @param css - what stands between "{" and "}", or in a style attribute
 * @returns only what it says itself
 */
export function lookOfCss(css: string): PageLook {
  const look: PageLook = {};
  for (const rule of css.split(';')) {
    const colon = rule.indexOf(':');
    const name = rule.slice(0, Math.max(colon, 0)).trim().toLowerCase();
    const value = rule
      .slice(colon + 1)
      .replace('!important', '')
      .trim()
      .toLowerCase();
    if (name === 'font-weight') look.isBold = /^bold/.test(value) || Number(value) >= 600;
    else if (name === 'font-style') look.isItalic = /^(?:italic|oblique)/.test(value);
    else if (name === 'display') look.isHidden = value === 'none';
    else if (name === 'visibility' && value === 'hidden') look.isHidden = true;
    // Word's own word for hidden text.
    else if (name === 'mso-hide' && value === 'all') look.isHidden = true;
  }
  return look;
}

/** The sheet without its remarks. */
function withoutRemarks(css: string): string {
  let kept = '';
  let place = 0;
  for (;;) {
    const start = css.indexOf('/*', place);
    if (start === -1) return kept + css.slice(place);
    kept += css.slice(place, start);
    const end = css.indexOf('*/', start + 2);
    if (end === -1) return kept;
    place = end + 2;
  }
}

/** Adds one rule to the looks. */
function addRule(looks: ClassLooks, selectors: string, css: string) {
  const look = lookOfCss(css);
  if (Object.keys(look).length === 0) return;
  for (const selector of selectors.split(',')) {
    const name = selector.trim();
    if (ONE_CLASS.test(name)) looks.set(name, { ...looks.get(name), ...look });
  }
}

/** Adds the rules of one sheet to the looks. */
function addSheet(looks: ClassLooks, sheet: string) {
  /** What stands before each open "{". */
  const open: string[] = [];
  // Each piece ends at a "{", which opens something, or at a "}", which closes it.
  for (const piece of withoutRemarks(sheet).split(/(?<=[{}])/)) {
    const words = piece.slice(0, -1).trim();
    if (piece.endsWith('{')) open.push(words);
    if (!piece.endsWith('}')) continue;
    const selectors = open.pop() ?? '';
    if (open.every((block) => SCREEN_BLOCK.test(block))) addRule(looks, selectors, words);
  }
}

/**
 * Reads style sheets.
 *
 * @param sheets - their text, in order; a later rule wins
 * @param before - the looks of the sheets before them
 * @returns the look of each class
 */
export function classLooks(sheets: string[], before: ClassLooks = new Map()): ClassLooks {
  if (sheets.length === 0) return before;
  const looks: ClassLooks = new Map(before);
  for (const sheet of sheets) addSheet(looks, sheet);
  return looks;
}

/**
 * The look of an element, by its classes and its own style.
 *
 * @param element - the element
 * @param looks - from classLooks()
 * @returns what is said about it; its own style wins
 */
export function lookOfElement(element: Element, looks: ClassLooks): PageLook {
  const look: PageLook = {};
  const tag = element.tagName.toLowerCase();
  for (const name of element.classList) {
    Object.assign(look, looks.get(`.${name}`), looks.get(`${tag}.${name}`));
  }
  return Object.assign(look, lookOfCss(element.getAttribute('style') ?? ''));
}

/**
 * Writes a look as the style that the paste cleaning keeps.
 *
 * @param look - the look
 * @returns the text for a style attribute, or '' when there is nothing to say
 */
export function styleText({ isBold, isItalic }: PageLook): string {
  const bold = isBold === undefined ? [] : [`font-weight: ${isBold ? 700 : 400}`];
  return [...bold, ...(isItalic === true ? ['font-style: italic'] : [])].join('; ');
}
