/**
 * CountingNumber: a big number on the About us page that counts up from 0 once, as it comes into
 * view (ABOUT-3, board v5.8; its own part since S1-E5-15).
 *
 * The count is for the eyes only: screen readers read the final number from the start, once, and
 * with less motion asked for the number never moves. A browser without IntersectionObserver shows
 * the final number.
 * Who draws it: BigNumbersBlock and AboutNumbers. What it calls: nothing.
 */
import { useEffect, useRef, useState } from 'react';

/** How long a count takes, as the board's. */
const countMilliseconds = 900;

/** What the number needs. */
interface CountingNumberProps {
  /** The number to count up to, or null for words that stand still ("1 in 3"). */
  end: number | null;
  /** Writes a number as the page shows it ("24,150", "754 m"). */
  write: (count: number) => string;
  /** What stands there once the count is over, and what screen readers read. */
  finalWords: string;
  /** The type style and colour. */
  className: string;
}

/**
 * Renders the number.
 *
 * @returns the number, final for screen readers
 */
export function CountingNumber({ end, write, finalWords, className }: CountingNumberProps) {
  // How far the count is, or null while the final number shows.
  const [count, setCount] = useState<number | null>(null);
  const element = useRef<HTMLElement>(null);
  useEffect(() => {
    const target = element.current;
    const wantsLessMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (end === null || target === null || wantsLessMotion || !('IntersectionObserver' in window))
      return;
    let frame = 0;
    // Step 1: wait until 60% of the number is in view, as the board does.
    const observer = new IntersectionObserver(
      (entries) => {
        if (!entries.some((entry) => entry.isIntersecting)) return;
        observer.disconnect();
        // Step 2: start at 0, then step to the final number over the count's time.
        const start = performance.now();
        const step = (now: number) => {
          const share = Math.min(1, Math.max(0, now - start) / countMilliseconds);
          setCount(share < 1 ? Math.round(end * share) : null);
          if (share < 1) frame = requestAnimationFrame(step);
        };
        frame = requestAnimationFrame(step);
      },
      { threshold: 0.6 },
    );
    observer.observe(target);
    return () => {
      observer.disconnect();
      cancelAnimationFrame(frame);
    };
  }, [end]);
  return (
    <b ref={element} className={className}>
      <span aria-hidden="true">{count === null ? finalWords : write(count)}</span>
      <span className="sr-only">{finalWords}</span>
    </b>
  );
}
