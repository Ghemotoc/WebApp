/**
 * useJourneyGlide: moves the About us journey's line and opens its stops as the reader scrolls
 * (ABOUT-5b and 5e, board v10; Robert, 22 Dec 2026, 20:33 and 20:45 UTC).
 *
 * What happens, frame by frame, while something moves:
 *   1. Stops the reader has scrolled past open at once, without the show, and the page keeps its
 *      place, so a hard flick or a reload further down leaves no stop closed.
 *   2. With the journey off the bottom of the screen again, it starts afresh, so it plays on
 *      every visit.
 *   3. The line's tip glides after its goal (lib/journeyGlide.ts). Reaching a dot, it rests there
 *      and that stop opens, so stops open one after the other.
 * Each stop opens by itself once; after that it is the reader's to close or open.
 * For anyone who asked their system for less motion the line stays drawn to today's stop and
 * nothing opens on its own (WCAG 2.2, 2.3.3).
 *
 * Who calls it: JourneyThreadLine. What it calls: journeyGlide.ts and the browser's layout,
 * scroll and frame events.
 */
import { useEffect, useRef, useState, type RefObject } from 'react';
import { flushSync } from 'react-dom';

import { journeyGoal, nextTip, restOnDot } from '../lib/journeyGlide';

/** Where the line's pieces sit, in pixels from the top of the list. */
export interface JourneyThread {
  /** The centre of the first stop's dot. */
  start: number;
  /** The centre of today's dot: the red part ends here. */
  now: number;
  /** How far the line has been drawn. */
  tip: number;
  /** The centre of the last stop's dot: the dashed part starts here. */
  last: number;
  /** The centre of the open end's dot. */
  end: number;
}

/** What the journey does when the line reaches, passes or leaves its stops. */
export interface JourneyEvents {
  /** The line reached a stop's dot: open it with the show. */
  onArrive: (position: number) => void;
  /** The reader is already past these stops: open them at once. */
  onPassed: (positions: number[]) => void;
  /** The journey is below the screen again: close it, ready to play again. */
  onRestart: () => void;
}

/** What the hook needs. */
export interface JourneyGlideOptions extends JourneyEvents {
  /** The list of stops. */
  listRef: RefObject<HTMLElement | null>;
  /** The stops' dots in order, the open end last. */
  dotRefs: RefObject<(HTMLElement | null)[]>;
  /** How many stops can open (the open end left out). */
  stopCount: number;
  /** The place of today's stop (0 when none is marked). */
  nowIndex: number;
}

/** What one run of the glide remembers between frames. */
interface GlideMemory {
  tip: number;
  lastFrame: number;
  /** Until when the line rests on a dot (the frame clock, in milliseconds). */
  restUntil: number;
  /** The stops that have opened by themselves. */
  seen: Set<number>;
}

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
 * Whether two measures put every piece in the same place.
 *
 * @returns true when nothing moved
 */
function isSameThread(first: JourneyThread | null, second: JourneyThread): boolean {
  if (first === null) return false;
  const keys: (keyof JourneyThread)[] = ['start', 'now', 'tip', 'last', 'end'];
  return keys.every((key) => first[key] === second[key]);
}

/**
 * Opens the stops the reader has already scrolled past, at once and without moving the page.
 *
 * @param list - the list of stops
 * @param options - the dots, how many stops there are and what opening them does
 * @param memory - the glide's memory; the opened stops are marked as seen
 */
function openPassedStops(
  list: HTMLElement,
  options: JourneyGlideOptions,
  memory: GlideMemory,
): void {
  // Step 1: the stops whose whole card is above the screen.
  const passed: number[] = [];
  for (let position = 0; position < options.stopCount; position += 1) {
    const stop = options.dotRefs.current[position]?.closest('li');
    const isAbove = stop != null && stop.getBoundingClientRect().bottom < 0;
    if (isAbove && !memory.seen.has(position)) passed.push(position);
  }
  if (passed.length === 0) return;
  passed.forEach((position) => memory.seen.add(position));
  // Step 2: open them now, with the unfolding off (AboutMotionStyles), and measure the growth.
  const heightBefore = list.offsetHeight;
  list.toggleAttribute('data-instant', true);
  flushSync(() => options.onPassed(passed));
  const growth = list.offsetHeight - heightBefore;
  // Step 3: browsers with scroll anchoring keep the reader's place by themselves; in the others
  // (Safari) the page moves by what was added.
  if (!CSS.supports('overflow-anchor', 'auto')) {
    window.scrollBy({ top: growth, behavior: 'instant' });
  }
  window.requestAnimationFrame(() => list.toggleAttribute('data-instant', false));
}

/**
 * Opens the next stop when the line's tip has reached its dot, and rests the line there.
 *
 * @param centres - the dots' centres
 * @param goal - where the line is heading
 * @param time - the frame's time
 * @param options - how many stops there are and what opening one does
 * @param memory - the glide's memory
 */
function arriveAtNextStop(
  centres: number[],
  { goal, time }: { goal: number; time: number },
  options: JourneyGlideOptions,
  memory: GlideMemory,
): void {
  if (time < memory.restUntil) return;
  for (let position = 0; position < options.stopCount; position += 1) {
    if (memory.seen.has(position)) continue;
    const centre = centres[position] ?? 0;
    if (centre > memory.tip + 1) return;
    memory.seen.add(position);
    memory.restUntil = time + restOnDot(goal - centre);
    memory.tip = Math.min(memory.tip, centre);
    options.onArrive(position);
    return;
  }
}

/**
 * One frame of the glide: steps 1 to 3 of the header.
 *
 * @returns true when the line has caught up and nothing is left to open here
 */
function glideOneFrame(
  list: HTMLElement,
  time: number,
  options: JourneyGlideOptions,
  memory: GlideMemory,
): boolean {
  openPassedStops(list, options, memory);
  const box = list.getBoundingClientRect();
  if (box.top > window.innerHeight && memory.seen.size > 0) {
    memory.seen.clear();
    memory.tip = 0;
    memory.restUntil = 0;
    options.onRestart();
  }
  const goal = journeyGoal(box.top, box.height, window.innerHeight);
  // A tab that slept has a long first frame: count at most a twentieth of a second. The first
  // frame's clock can read a little earlier than the moment that asked for it: never below 0.
  const seconds = Math.max(0, Math.min(0.05, (time - memory.lastFrame) / 1000));
  memory.lastFrame = time;
  const isResting = time < memory.restUntil;
  memory.tip = nextTip({ tip: memory.tip, goal, screenTop: -box.top }, seconds, isResting);
  arriveAtNextStop(dotCentres(list, options.dotRefs.current), { goal, time }, options, memory);
  return time >= memory.restUntil && Math.abs(goal - memory.tip) < 0.5;
}

/**
 * Measures the line's pieces.
 *
 * @param list - the list of stops
 * @param options - the dots, how many stops there are and today's
 * @param tip - how far the line is drawn, or null to draw it to today's stop (less motion)
 * @returns where the pieces sit
 */
function measureThread(
  list: HTMLElement,
  { dotRefs, stopCount, nowIndex }: JourneyGlideOptions,
  tip: number | null,
): JourneyThread {
  const centres = dotCentres(list, dotRefs.current);
  const start = centres[0] ?? 0;
  const last = centres[stopCount - 1] ?? start;
  const now = centres[nowIndex] ?? start;
  return {
    start,
    now,
    tip: tip === null ? now : Math.min(Math.max(tip, start), last),
    last,
    end: centres[stopCount] ?? last,
  };
}

/**
 * Runs the glide while the journey is on the page.
 *
 * @param options - the list, its dots, today's place and what opening a stop does
 * @returns where the line's pieces sit, or null before the first measure
 */
export function useJourneyGlide(options: JourneyGlideOptions): JourneyThread | null {
  const [thread, setThread] = useState<JourneyThread | null>(null);
  // The latest options, so the scroll listener is added once.
  const optionsRef = useRef(options);
  useEffect(() => {
    optionsRef.current = options;
  });

  useEffect(() => {
    const list = options.listRef.current;
    if (list === null) return;
    const lessMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
    const memory: GlideMemory = { tip: 0, lastFrame: 0, restUntil: 0, seen: new Set() };
    let frame = 0;
    // One frame: move, open, measure, and ask for the next one until the line has caught up.
    const run = (time: number) => {
      frame = 0;
      const isSettled = lessMotion.matches || glideOneFrame(list, time, optionsRef.current, memory);
      const next = measureThread(list, optionsRef.current, lessMotion.matches ? null : memory.tip);
      setThread((current) => (isSameThread(current, next) ? current : next));
      if (!isSettled) frame = window.requestAnimationFrame(run);
    };
    const wake = () => {
      if (frame !== 0) return;
      memory.lastFrame = performance.now();
      frame = window.requestAnimationFrame(run);
    };
    wake();
    // The list grows as words unfold, so the line is measured again until it stands still.
    const sizes = new ResizeObserver(wake);
    sizes.observe(list);
    window.addEventListener('scroll', wake, { passive: true });
    window.addEventListener('resize', wake);
    return () => {
      window.cancelAnimationFrame(frame);
      sizes.disconnect();
      window.removeEventListener('scroll', wake);
      window.removeEventListener('resize', wake);
    };
  }, [options.listRef]);

  return thread;
}
