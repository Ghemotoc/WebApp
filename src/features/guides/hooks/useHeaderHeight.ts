/**
 * useHeaderHeight: how tall the site's header is now (story S1-E11-123).
 *
 * The header stays at the top of the window, and its height changes with the screen, the zoom, a
 * phone's notch and the language, so what sticks under it asks for the real number.
 * Who calls it: GuideReading. What it calls: ResizeObserver, on the shell's header (.site-bar).
 */
import { useLayoutEffect, useState } from 'react';

/** The desktop header's height, used until it is measured. */
const usualHeight = 72;

/**
 * Measures the header, now and whenever it changes.
 *
 * @returns its height in pixels
 */
export function useHeaderHeight(): number {
  const [height, setHeight] = useState(usualHeight);
  useLayoutEffect(() => {
    // Step 1: a page drawn without the shell (a test) keeps the usual height.
    const header = document.querySelector<HTMLElement>('header.site-bar');
    if (header === null || typeof ResizeObserver === 'undefined') return;
    // Step 2: measure now, so nothing jumps, then again on every change.
    const measure = () => setHeight(header.offsetHeight);
    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(header);
    return () => observer.disconnect();
  }, []);
  return height;
}
