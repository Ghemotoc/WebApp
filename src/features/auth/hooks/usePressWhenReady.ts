/**
 * usePressWhenReady: keeps a press on a button until the page has what the press needs (S1-E2-35).
 *
 * On a slow connection "Join free" can be pressed before the Terms, the Privacy notice and the age
 * rules are there. The press isn't lost: the button shows that it is working, and the sign-up goes
 * on by itself, with what the form holds at that moment.
 * Who calls it: useSignUpForm. What it calls: the functions it is given.
 */
import { useEffect, useEffectEvent, useState } from 'react';

/** What the hook needs to know about the page. */
interface PressWhenReadyOptions<Way> {
  /** True once everything the press needs has loaded. */
  isReady: boolean;
  /** True when it couldn't be loaded; the page says so, and the button can be pressed again. */
  hasFailed: boolean;
  /** Loads it again; the promise ends when the answer or the failure is there. */
  retry: () => Promise<unknown>;
  /** What a press does once the page is ready. */
  onGo: (way: Way) => void;
}

/**
 * Holds one press until the page is ready.
 *
 * @param options - whether the page is ready or failed, how to load again and what a press does
 * @returns press(way), which goes at once or waits, and isWaiting, true while a press is held
 */
export function usePressWhenReady<Way>(options: PressWhenReadyOptions<Way>) {
  const { isReady, hasFailed, retry } = options;
  // In an object, so that any value can be a way.
  const [held, setHeld] = useState<{ way: Way } | null>(null);
  const [isRetrying, setIsRetrying] = useState(false);

  /** Lets go of the held press: it goes on when the page is ready, and ends when loading failed. */
  const letGo = useEffectEvent((press: { way: Way }) => {
    setHeld(null);
    if (isReady) options.onGo(press.way);
  });
  useEffect(() => {
    if (held !== null && (isReady || hasFailed)) letGo(held);
  }, [held, isReady, hasFailed]);

  /**
   * Goes at once when the page is ready. Otherwise holds the press, after a new try when the last
   * one failed. A second press while one is held does nothing, so nothing is sent twice.
   *
   * @param way - which button was pressed
   */
  async function press(way: Way) {
    if (held !== null || isRetrying) return;
    if (isReady) return options.onGo(way);
    if (hasFailed) {
      setIsRetrying(true);
      // A new failure isn't an error here: the page shows it from the query itself.
      await retry().catch(() => undefined);
      setIsRetrying(false);
    }
    setHeld({ way });
  }

  return { press, isWaiting: held !== null || isRetrying };
}
