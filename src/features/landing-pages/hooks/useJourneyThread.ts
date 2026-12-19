/**
 * useJourneyThread: measures the About us journey's red thread as the visitor scrolls (ABOUT-3,
 * board v5.8; Robert, 19 Dec 2026, 16:21 UTC: "the red line stops at Stage 1", stops open one at a
 * time on scroll).
 *
 * The thread runs down the middle of the stops' dots. This hook says where its pieces start and
 * end, in pixels from the top of the list: the red part from the first stop to today's stop, the
 * plum part from today's stop down to the "scroll tip" (60% of the way down the screen), and the
 * dashed part from the last stop to the open end ("?"). It also tells the journey which stop the
 * tip has passed, so that stop opens, until the visitor opens one themselves.
 * For anyone who asked their system for less motion the thread stays drawn to today's stop and
 * nothing opens on its own (WCAG 2.2, 2.3.3).
 *
 * Who calls it: JourneyBlock. What it calls: the browser's layout and scroll events only.
 */
import { useCallback, useEffect, useRef, useState, type RefObject } from 'react';

/** Where the thread's pieces sit, in pixels from the top of the list. */
export interface JourneyThread {
  /** The centre of the first stop's dot. */
  start: number;
  /** The centre of today's dot: the red part ends here. */
  now: number;
  /** How far the plum part has reached, between today's dot and the last stop's dot. */
  tip: number;
  /** The centre of the last stop's dot: the dashed part starts here. */
  last: number;
  /** The centre of the open end's dot. */
  end: number;
}

/** What the hook needs. */
interface JourneyThreadOptions {
  /** The list of stops. */
  listRef: RefObject<HTMLElement | null>;
  /** The stops' dots in order, the open end last. */
  dotRefs: RefObject<(HTMLElement | null)[]>;
  /** How many dots there are now (the stops plus the open end), so stale ones are left out. */
  dotCount: number;
  /** The place of today's stop (0 when none is marked). */
  nowIndex: number;
  /** Something that changes when a card opens or closes, so the thread is measured again. */
  layoutKey: number;
  /** Called with the furthest stop the scroll tip has passed, or 0 before it reaches any. */
  onReach: (stopIndex: number) => void;
}

/**
 * How far down the screen the scroll tip sits (board v5.8). "Follow the thread" (CoverWallHero)
 * scrolls the first dot to the same height.
 */
export const journeyTipShare = 0.6;

/**
 * The centre of each dot, in pixels from the top of the list.
 *
 * @param list - the list of stops
 * @param dots - the dots in order
 * @returns their centres, 0 for a dot that is missing
 */
function dotCentres(list: HTMLElement, dots: (HTMLElement | null)[]): number[] {
  const listTop = list.getBoundingClientRect().top;
  return dots.map((dot) => {
    if (dot === null) return 0;
    const box = dot.getBoundingClientRect();
    return box.top + box.height / 2 - listTop;
  });
}

/**
 * The furthest stop whose dot the scroll tip has passed, or -1 for none.
 *
 * @param centres - the stops' dot centres (the open end left out)
 * @param tipInList - the scroll tip, in pixels from the top of the list
 * @returns the stop's place
 */
function reachedStop(centres: number[], tipInList: number): number {
  let reached = -1;
  centres.forEach((centre, position) => {
    if (centre <= tipInList) reached = position;
  });
  return reached;
}

/**
 * Whether two measures put every piece in the same place.
 *
 * @returns true when nothing moved
 */
function isSameThread(first: JourneyThread, second: JourneyThread): boolean {
  const keys: (keyof JourneyThread)[] = ['start', 'now', 'tip', 'last', 'end'];
  return keys.every((key) => first[key] === second[key]);
}

/**
 * Whether the visitor asked their system for less motion.
 *
 * @returns true when they did
 */
function wantsLessMotion(): boolean {
  return window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}

/**
 * Measures the thread and follows the scroll.
 *
 * @returns where the thread's pieces sit, or null before the first measure
 */
export function useJourneyThread({
  listRef,
  dotRefs,
  dotCount,
  nowIndex,
  layoutKey,
  onReach,
}: JourneyThreadOptions): JourneyThread | null {
  const [thread, setThread] = useState<JourneyThread | null>(null);
  // The latest onReach, so the scroll listener never needs to be added again.
  const reachRef = useRef(onReach);
  useEffect(() => {
    reachRef.current = onReach;
  }, [onReach]);

  const measure = useCallback(() => {
    const list = listRef.current;
    if (list === null) return;
    // Step 1: where every dot sits now.
    const centres = dotCentres(list, dotRefs.current.slice(0, dotCount));
    const stops = centres.slice(0, -1);
    const now = stops[nowIndex] ?? 0;
    const last = stops.at(-1) ?? 0;
    // Step 2: the scroll tip, kept between today's dot and the last stop's.
    const isStill = wantsLessMotion();
    const tipInList = window.innerHeight * journeyTipShare - list.getBoundingClientRect().top;
    const tip = isStill ? now : Math.min(Math.max(tipInList, now), last);
    const next = { start: stops[0] ?? 0, now, tip, last, end: centres.at(-1) ?? last };
    // Keep the same object when nothing moved, so scrolling doesn't redraw the journey.
    setThread((current) => (current !== null && isSameThread(current, next) ? current : next));
    // Step 3: open the stop the tip has passed (never when less motion is asked for). Before the
    // tip reaches any stop, the first one (age 14) stays open (board v5.6; Robert, 19 Dec 2026,
    // 16:33 UTC).
    const reached = reachedStop(stops, tipInList);
    if (!isStill) reachRef.current(Math.max(reached, 0));
  }, [listRef, dotRefs, dotCount, nowIndex]);

  useEffect(() => {
    // Measure at most once a frame while the visitor scrolls or resizes the window.
    let frame = 0;
    const onChange = () => {
      if (frame !== 0) return;
      frame = window.requestAnimationFrame(() => {
        frame = 0;
        measure();
      });
    };
    onChange();
    window.addEventListener('scroll', onChange, { passive: true });
    window.addEventListener('resize', onChange);
    return () => {
      window.cancelAnimationFrame(frame);
      window.removeEventListener('scroll', onChange);
      window.removeEventListener('resize', onChange);
    };
  }, [measure, layoutKey]);

  return thread;
}
