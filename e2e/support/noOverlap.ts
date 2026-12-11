/**
 * noOverlap: finds visible headings and controls whose boxes cross each other (NEWLOOK-QA; Robert's
 * size and fit rules, 11 Dec 2026, "Checks the builder runs", item 5: "boxes of text, buttons and
 * pictures do not intersect"; CLAUDE.md rule 21: nothing overlaps).
 *
 * How it measures, inside the page:
 * - it takes every visible heading (h1 to h6, role="heading") and every control a person can press
 *   or type in (links, buttons, fields and elements with a control role);
 * - each element's boxes are its line boxes (getClientRects), so a link that wraps over two lines
 *   is two boxes, not one large rectangle that would cross its neighbours;
 * - each box is trimmed to every ancestor that hides or scrolls its overflow, so a cover scrolled
 *   out of a shelf doesn't count;
 * - two elements overlap when a box of one crosses a box of the other by more than 2 px both ways.
 * What it leaves out: hidden elements (display none, visibility hidden, opacity 0, 1 px screen
 * reader text, aria-hidden, inert), an element inside the other (a heading inside its card's
 * link), a button drawn wholly inside a text field (a search field's clear button) and a pair
 * where only one side sits in a fixed or sticky bar (content scrolling under the
 * top bar or the phone's tab bar is how those bars work, not an overlap).
 * Who uses it: e2e/size-and-fit.spec.ts and e2e/break-test.spec.ts through findOverlaps() and
 * expectNoOverlaps(). What it calls: Playwright's page.evaluate, so it runs in the page.
 */
import { expect, type Page } from '@playwright/test';

/** The elements the check compares. */
const comparedSelector = [
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  '[role="heading"]',
  'a[href]',
  'button',
  'input:not([type="hidden"])',
  'select',
  'textarea',
  '[role="button"]',
  '[role="link"]',
  '[role="tab"]',
  '[role="checkbox"]',
  '[role="radio"]',
  '[role="switch"]',
  '[role="menuitem"]',
].join(', ');

/**
 * Lists every pair of visible headings and controls that overlap on screen now.
 *
 * @param page - a page, loaded and settled
 * @returns one "first ⟷ second" line per pair, empty when nothing overlaps
 */
export async function findOverlaps(page: Page): Promise<string[]> {
  return page.evaluate((selector) => {
    type Box = { left: number; top: number; right: number; bottom: number };

    /** A short name for the report: tag, accessible label or first words. */
    function describe(element: Element): string {
      const label = element.getAttribute('aria-label') ?? (element.textContent ?? '').trim();
      return `${element.tagName.toLowerCase()} "${label.replace(/\s+/g, ' ').slice(0, 40)}"`;
    }

    /** True for an element nobody sees: hidden, transparent, 1 px or kept for screen readers. */
    function isHidden(element: Element): boolean {
      if (element.closest('[aria-hidden="true"], [inert]') !== null) return true;
      // checkVisibility also looks at the ancestors: a closed details, a parent faded to 0.
      if (!element.checkVisibility({ opacityProperty: true, visibilityProperty: true }))
        return true;
      const style = getComputedStyle(element);
      const box = element.getBoundingClientRect();
      return box.width <= 1 || box.height <= 1 || style.clipPath === 'inset(50%)';
    }

    /** True when the element sits in a fixed or sticky bar. */
    function isInFixedBar(element: Element): boolean {
      for (
        let current: Element | null = element;
        current !== null;
        current = current.parentElement
      ) {
        const position = getComputedStyle(current).position;
        if (position === 'fixed' || position === 'sticky') return true;
      }
      return false;
    }

    /** Trims a box to every ancestor that hides or scrolls its overflow. */
    function clipToAncestors(element: Element, box: Box): Box | null {
      let clipped = { ...box };
      for (let parent = element.parentElement; parent !== null; parent = parent.parentElement) {
        const style = getComputedStyle(parent);
        if (style.overflowX === 'visible' && style.overflowY === 'visible') continue;
        const edge = parent.getBoundingClientRect();
        clipped = {
          left: Math.max(clipped.left, edge.left),
          top: Math.max(clipped.top, edge.top),
          right: Math.min(clipped.right, edge.right),
          bottom: Math.min(clipped.bottom, edge.bottom),
        };
        if (clipped.right - clipped.left <= 1 || clipped.bottom - clipped.top <= 1) return null;
      }
      return clipped;
    }

    /** The element's visible line boxes. */
    function visibleBoxes(element: Element): Box[] {
      const boxes: Box[] = [];
      for (const rect of Array.from(element.getClientRects())) {
        if (rect.width <= 1 || rect.height <= 1) continue;
        const clipped = clipToAncestors(element, rect);
        if (clipped !== null) boxes.push(clipped);
      }
      return boxes;
    }

    /**
     * True for a button drawn inside a text field on purpose (a search field's clear or submit
     * button, a password field's Show): its whole box sits within the field's box.
     */
    function isButtonInsideField(field: Element, fieldBoxes: Box[], buttonBoxes: Box[]): boolean {
      if (!(field instanceof HTMLInputElement || field instanceof HTMLTextAreaElement))
        return false;
      const fieldBox = fieldBoxes[0];
      if (fieldBox === undefined) return false;
      return buttonBoxes.every(
        (box) =>
          box.left >= fieldBox.left - 1 &&
          box.right <= fieldBox.right + 1 &&
          box.top >= fieldBox.top - 1 &&
          box.bottom <= fieldBox.bottom + 1,
      );
    }

    /** True when two boxes cross by more than 2 px in both directions. */
    function cross(first: Box, second: Box): boolean {
      const width = Math.min(first.right, second.right) - Math.max(first.left, second.left);
      const height = Math.min(first.bottom, second.bottom) - Math.max(first.top, second.top);
      return width > 2 && height > 2;
    }

    // Step 1: every visible heading and control, with its boxes.
    const measured = Array.from(document.querySelectorAll(selector))
      .filter((element) => !isHidden(element))
      .map((element) => ({ element, boxes: visibleBoxes(element), fixed: isInFixedBar(element) }))
      .filter((item) => item.boxes.length > 0);

    // Step 2: compare each pair once, skipping nested pairs and fixed-bar-against-page pairs.
    const pairs: string[] = [];
    for (const [place, one] of measured.entries()) {
      for (const two of measured.slice(place + 1)) {
        if (one.element.contains(two.element) || two.element.contains(one.element)) continue;
        if (one.fixed !== two.fixed) continue;
        if (isButtonInsideField(one.element, one.boxes, two.boxes)) continue;
        if (isButtonInsideField(two.element, two.boxes, one.boxes)) continue;
        const overlaps = one.boxes.some((box) => two.boxes.some((other) => cross(box, other)));
        if (overlaps) pairs.push(`${describe(one.element)} ⟷ ${describe(two.element)}`);
      }
    }
    return pairs;
  }, comparedSelector);
}

/**
 * Fails the test when any visible heading or control overlaps another, listing each pair.
 *
 * @param page - a page, loaded and settled
 * @param where - what the report calls the view, for example "/library at 320 px"
 */
export async function expectNoOverlaps(page: Page, where: string): Promise<void> {
  const pairs = await findOverlaps(page);
  expect(pairs, `overlapping headings or controls on ${where}`).toEqual([]);
}
