/**
 * useMissingPartsFocus: after a refused publish of a recipe or a guide, closes the Publish dialog
 * and moves focus to the list of what is missing (COOK-QA).
 *
 * Why: the list sits at the top of the chapter, behind the dialog. Left open, the dialog hid the
 * answer to "why didn't it publish?".
 * Who calls it: ChapterEditorPage. Where it goes next: MissingPartsList, found by its id.
 */
import { useEffect, useState } from 'react';

import { MISSING_PARTS_LIST_ID } from '../lib/missingPartsList';

/**
 * Prepares the move from the dialog to the list.
 *
 * @param closeDialog - closes the Publish dialog
 * @returns the function to run after each refused publish
 */
export function useMissingPartsFocus(closeDialog: () => void): () => void {
  // Counted, not a yes or no, so a second refusal moves focus again.
  const [refusals, setRefusals] = useState(0);
  // Runs after the dialog's own effect closed it: until then the page behind can't take focus,
  // and closing hands focus back to the Publish button first.
  useEffect(() => {
    if (refusals === 0) return;
    document.getElementById(MISSING_PARTS_LIST_ID)?.focus();
  }, [refusals]);
  return () => {
    closeDialog();
    setRefusals((count) => count + 1);
  };
}
