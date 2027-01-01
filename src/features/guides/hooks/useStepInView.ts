/**
 * useStepInView: which step of a guide the reader is at (story S1-E11-123).
 *
 * Who calls it: GuideReading, which hands the number to the contents beside the steps and to the
 * bar on small screens. What it calls: IntersectionObserver, on each step's own element.
 */
import { useEffect, useState } from 'react';

import { stepAnchor } from '../lib/stepAnchors';

/**
 * How far below the top of the window the reading line sits. A step opened from the contents stops
 * at most 176 px down (under the header and the bar), so it has always passed this line.
 */
const readingLine = 180;

/**
 * Follows the reader through the steps: the current one is the first that reaches below the
 * reading line. Past the last step, and before the first, the nearest step stays the current one.
 *
 * @param stepCount - how many steps the guide has
 * @returns the current step's number, from 1
 */
export function useStepInView(stepCount: number): number {
  const [current, setCurrent] = useState(1);
  useEffect(() => {
    // Step 1: a browser (or a test) without the observer keeps the first step marked.
    if (typeof IntersectionObserver === 'undefined') return;
    const numbers = Array.from({ length: stepCount }, (_, index) => index + 1);
    const numberOf = new Map<Element, number>();
    const inView = new Set<number>();
    // Step 2: keep the list of steps below the line; the first of them is the one being read.
    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          const number = numberOf.get(entry.target);
          if (number === undefined) continue;
          if (entry.isIntersecting) inView.add(number);
          else inView.delete(number);
        }
        if (inView.size > 0) setCurrent(Math.min(...inView));
        // No step on the screen and the steps still to come: a jump back up to the title and its
        // picture starts the contents over (S1-E11-126).
        else if (entries.some((entry) => entry.boundingClientRect.top > readingLine)) setCurrent(1);
      },
      { rootMargin: `-${readingLine}px 0px 0px 0px` },
    );
    // Step 3: watch each step, from its heading to its end.
    for (const number of numbers) {
      const element = document.getElementById(stepAnchor(number));
      if (element === null) continue;
      numberOf.set(element, number);
      observer.observe(element);
    }
    return () => observer.disconnect();
  }, [stepCount]);
  return current;
}
