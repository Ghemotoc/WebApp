/**
 * useThreadReveal: draws the thread through "Start in 3 steps" once, when the steps come into view
 * (S1-E11-85; the drawing Robert approved on 23 Dec 2026).
 *
 * The page arrives with the thread already drawn, so a visitor who asked for less motion, a
 * browser without IntersectionObserver and a visitor who lands below the steps never wait for it.
 * Only when motion is welcome and the steps are still below the screen does the thread go back
 * and wait (WCAG 2.2, 2.3.3).
 * Who calls it: LandingSteps. What it calls: nothing outside the browser.
 */
import { useEffect, useState, type RefObject } from 'react';

/** How much of the list must be on screen before the thread runs. */
const visibleShare = 0.4;

/**
 * Whether the thread is still waiting to be drawn.
 *
 * @param list - the list of steps
 * @returns true while the thread waits below the screen
 */
export function useThreadReveal(list: RefObject<HTMLElement | null>): boolean {
  const [isWaiting, setIsWaiting] = useState(false);
  useEffect(() => {
    const element = list.current;
    // Step 1: leave the thread drawn when the browser can't watch, or motion isn't welcome.
    if (element === null || typeof IntersectionObserver === 'undefined') return undefined;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return undefined;
    // Step 2: the first report says whether the steps are still below; later ones, when they come
    // into view. The thread then runs once and the watching stops.
    const observer = new IntersectionObserver(
      ([entry]) => {
        if (entry === undefined) return;
        const isBelow = !entry.isIntersecting && entry.boundingClientRect.top > 0;
        const hasArrived = entry.isIntersecting && entry.intersectionRatio >= visibleShare;
        if (isBelow) setIsWaiting(true);
        if (hasArrived || (!entry.isIntersecting && !isBelow)) {
          setIsWaiting(false);
          observer.disconnect();
        }
      },
      { threshold: [0, visibleShare] },
    );
    observer.observe(element);
    return () => observer.disconnect();
  }, [list]);
  return isWaiting;
}
