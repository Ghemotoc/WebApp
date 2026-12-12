/**
 * useJoinPromptTiming: decides when the join prompt for visitors opens and remembers how it
 * closed (board A19; the rules are in lib/joinPromptRules.ts).
 *
 * Who calls it: components/JoinPromptHost.tsx, for visitors only.
 * What it calls: the rules, sessionStorage (this visit), localStorage ("Not now"), a timer, an
 * IntersectionObserver on the reader's chapter end (ChapterEnd's data-chapter-end), and the
 * askToJoin window event.
 */
import { useCallback, useEffect, useState } from 'react';

import { askToJoinEventName } from '../lib/askToJoin';
import {
  afterNotNow,
  afterPage,
  isJoinPromptPage,
  isReaderPage,
  isTypingIn,
  mayOpenOnItsOwn,
  millisecondsUntilRipe,
  readNotNow,
  readVisit,
  writeNotNow,
  writeVisit,
} from '../lib/joinPromptRules';

/** How the prompt closed: "Not now" (closed for 3 days) or Escape, a link or a click outside. */
export type JoinPromptClosing = 'notNow' | 'dismissed';

/** How often to look again while the visitor types or the chapter end isn't drawn yet. */
const lookAgainMilliseconds = 2000;

/**
 * Calls onSeen once the reader's chapter end is in sight (board A19: never mid-chapter).
 *
 * @param onSeen - called once
 * @returns a clean-up function
 */
function watchChapterEnd(onSeen: () => void): () => void {
  let observer: IntersectionObserver | null = null;
  // Step 1: the chapter end draws after the text loads, so look for it until it is there.
  const lookup = window.setInterval(() => {
    const chapterEnd = document.querySelector('[data-chapter-end]');
    if (chapterEnd === null || observer !== null) return;
    window.clearInterval(lookup);
    // Step 2: wait until any of it scrolls into sight.
    observer = new IntersectionObserver((entries) => {
      if (!entries.some((entry) => entry.isIntersecting)) return;
      observer?.disconnect();
      onSeen();
    });
    observer.observe(chapterEnd);
  }, lookAgainMilliseconds);
  return () => {
    window.clearInterval(lookup);
    observer?.disconnect();
  };
}

/**
 * Calls onFree once the visitor isn't typing in a field (board A19: never mid-typing).
 *
 * @param onFree - called once
 * @returns a clean-up function
 */
function waitUntilNotTyping(onFree: () => void): () => void {
  if (!isTypingIn(document.activeElement)) {
    onFree();
    return () => undefined;
  }
  const lookup = window.setInterval(() => {
    if (isTypingIn(document.activeElement)) return;
    window.clearInterval(lookup);
    onFree();
  }, lookAgainMilliseconds);
  return () => window.clearInterval(lookup);
}

/**
 * Counts this page in the visit and says whether the prompt may open on it by itself.
 *
 * @param pathname - the page's path
 * @returns the milliseconds to wait, or null when it may not open on this page
 */
function notePage(pathname: string): number | null {
  if (!isJoinPromptPage(pathname)) return null;
  const now = Date.now();
  const visit = readVisit(window.sessionStorage, now);
  const counted = afterPage(visit, pathname);
  writeVisit(window.sessionStorage, counted);
  if (!mayOpenOnItsOwn(counted, readNotNow(window.localStorage), now)) return null;
  return millisecondsUntilRipe(counted, now);
}

/**
 * Times the prompt for the page shown.
 *
 * @param pathname - the page's path (useLocation().pathname)
 * @returns isOpen, and close(how) for the dialog's buttons and Escape
 */
export function useJoinPromptTiming(pathname: string) {
  const [isOpen, setIsOpen] = useState(false);

  const open = useCallback(() => {
    // The visit remembers it showed, so it shows once a visit (board A19).
    const visit = readVisit(window.sessionStorage, Date.now());
    writeVisit(window.sessionStorage, { ...visit, hasShown: true });
    setIsOpen(true);
  }, []);

  // On each page: count it, then wait for the right moment (time, chapter end, not typing).
  useEffect(() => {
    const wait = notePage(pathname);
    if (wait === null) return undefined;
    const cleanUps: (() => void)[] = [];
    const openWhenFree = () => cleanUps.push(waitUntilNotTyping(open));
    const timer = window.setTimeout(() => {
      if (isReaderPage(pathname)) cleanUps.push(watchChapterEnd(openWhenFree));
      else openWhenFree();
    }, wait);
    return () => {
      window.clearTimeout(timer);
      cleanUps.forEach((cleanUp) => cleanUp());
    };
  }, [pathname, open]);

  // An action that needs an account opens it at once, whatever the timing says.
  useEffect(() => {
    window.addEventListener(askToJoinEventName, open);
    return () => window.removeEventListener(askToJoinEventName, open);
  }, [open]);

  const close = useCallback((how: JoinPromptClosing) => {
    if (how === 'notNow') {
      writeNotNow(window.localStorage, afterNotNow(readNotNow(window.localStorage), Date.now()));
    }
    setIsOpen(false);
  }, []);

  return { isOpen, close };
}
