/**
 * useUnsavedWarning: the browser asks "Leave site?" before a tab closes or reloads while a form
 * holds something that isn't saved (moved here from the translation editor by S1-E3-22, so the new
 * story form warns too).
 *
 * The browser shows its own words. Moving between pages inside the site doesn't fire it.
 * Who calls it: useNewStoryForm (src/features/writing/) and useTranslationEditor
 * (src/features/story-languages/).
 */
import { useEffect } from 'react';

/**
 * Warns while there is something to lose.
 *
 * @param isDirty - true while something typed isn't saved
 */
export function useUnsavedWarning(isDirty: boolean) {
  useEffect(() => {
    if (!isDirty) return undefined;
    /** Asks the browser to confirm leaving. */
    function warn(event: BeforeUnloadEvent) {
      event.preventDefault();
    }
    window.addEventListener('beforeunload', warn);
    return () => window.removeEventListener('beforeunload', warn);
  }, [isDirty]);
}
