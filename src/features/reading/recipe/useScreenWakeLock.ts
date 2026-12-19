/**
 * useScreenWakeLock: keeps the screen on while the cook view is open (COOK-4a, board K03: "The
 * screen stays on"), where the browser offers the Screen Wake Lock API. The browser drops the
 * lock when the tab is hidden, so it is asked for again when the tab comes back.
 * Who calls it: CookView. What it calls: navigator.wakeLock.
 */
import { useEffect, useState } from 'react';

/** The part of the Wake Lock API this hook uses (not in every browser's types). */
interface WakeLockSentinelLike {
  release: () => Promise<void>;
  addEventListener: (type: 'release', listener: () => void) => void;
}
interface NavigatorWithWakeLock {
  wakeLock?: { request: (type: 'screen') => Promise<WakeLockSentinelLike> };
}

/**
 * Holds a screen wake lock while `isActive` is true.
 *
 * @param isActive - true while the screen should stay on
 * @returns true while the lock is held, so the view only says "The screen stays on" when it does
 */
export function useScreenWakeLock(isActive: boolean): boolean {
  const [isHeld, setIsHeld] = useState(false);
  useEffect(() => {
    const wakeLock = (navigator as NavigatorWithWakeLock).wakeLock;
    if (!isActive || wakeLock === undefined) return;
    const askForLock = () => wakeLock.request('screen');
    let sentinel: WakeLockSentinelLike | null = null;
    let isStopped = false;
    // Ask for the lock; a refusal (low battery, a hidden tab) leaves the screen as it is.
    function ask() {
      askForLock()
        .then((lock) => {
          if (isStopped) return void lock.release();
          sentinel = lock;
          setIsHeld(true);
          lock.addEventListener('release', () => setIsHeld(false));
        })
        .catch(() => setIsHeld(false));
    }
    // The browser releases the lock when the tab hides: ask again when it shows.
    function onVisibility() {
      if (document.visibilityState === 'visible') ask();
    }
    ask();
    document.addEventListener('visibilitychange', onVisibility);
    return () => {
      isStopped = true;
      document.removeEventListener('visibilitychange', onVisibility);
      void sentinel?.release();
      setIsHeld(false);
    };
  }, [isActive]);
  return isHeld;
}
