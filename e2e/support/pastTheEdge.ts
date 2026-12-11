/**
 * pastTheEdge: names what makes a page scroll sideways, for a failure message (NEWLOOK-8b).
 *
 * Who calls it: the phone-width break tests (atlas-public-plan, atlas-storyline) when
 * `document.documentElement.scrollWidth` is wider than the window. What it calls: page.evaluate.
 */
import { type Page } from '@playwright/test';

/**
 * The innermost elements whose box ends past the screen's right edge, for a failure message.
 *
 * @param page - the page at phone width
 * @returns up to five "tag.classes" names, or an empty string
 */
export async function elementsPastTheEdge(page: Page): Promise<string> {
  return page.evaluate(() => {
    // An element inside a box that clips or scrolls sideways doesn't widen the page.
    const isClipped = (element: Element): boolean => {
      for (
        let box = element.parentElement;
        box !== null && box !== document.body;
        box = box.parentElement
      ) {
        if (getComputedStyle(box).overflowX !== 'visible') return true;
      }
      return false;
    };
    const past = [...document.querySelectorAll('body *')].filter(
      (element) =>
        element.getBoundingClientRect().right > window.innerWidth + 1 && !isClipped(element),
    );
    // Keep only the innermost: an element none of whose children also reach past the edge.
    const innermost = past.filter(
      (element) => !past.some((other) => element.contains(other) && other !== element),
    );
    // Nothing's box reaches past the edge, yet the page is wider: name the elements whose own
    // content is wider than the screen instead (an inline width, a pseudo-element, a transform).
    if (innermost.length === 0) {
      return [...document.querySelectorAll('body *')]
        .filter((element) => element.scrollWidth > window.innerWidth + 1)
        .slice(-5)
        .map(
          (element) =>
            `${element.tagName.toLowerCase()}.${String(element.getAttribute('class') ?? '').slice(0, 80)} (scrollWidth ${element.scrollWidth})`,
        )
        .join(' | ');
    }
    return innermost
      .slice(0, 5)
      .map(
        (element) =>
          `${element.tagName.toLowerCase()}.${String(element.getAttribute('class') ?? '').slice(0, 120)}`,
      )
      .join(' | ');
  });
}
