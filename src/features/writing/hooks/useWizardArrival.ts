/**
 * useWizardArrival: puts the writer in the right place each time the new story form changes
 * (S1-E3-19, the walk from joining to a first published piece, 23 Dec 2026).
 *
 * Why: the steps share one page. Next and Back swapped the fields but left the page scrolled to
 * the buttons, so the next step opened at its foot; and a refused Next showed its message above
 * the screen, so the button looked broken. Now a new step starts at the step row with the focus on
 * the form (its name is the step's, WCAG 2.4.3), and a refused press goes to the first field with
 * a mistake (WCAG 3.3.1).
 * Who calls it: NewStoryPage. What it calls: only the browser's scrolling and focus.
 */
import { useEffect, useRef, useState, type RefObject } from 'react';

/** Fields that hold a mistake: the inputs say so themselves, groups of buttons with data-invalid. */
const mistakeSelector = '[aria-invalid="true"], [data-invalid="true"]';

/** What can take the focus inside a group of buttons or a labels row. */
const focusableSelector = 'button, input, select, textarea';

/**
 * Moves focus to the first field with a mistake, in the page's order.
 *
 * @param form - the open step's form
 */
function focusFirstMistake(form: HTMLFormElement): void {
  const field = form.querySelector<HTMLElement>(mistakeSelector);
  if (field === null) return;
  // A group (the category cards, the rating) can't take the focus itself: its first control does.
  const target = field.matches(focusableSelector)
    ? field
    : field.querySelector<HTMLElement>(focusableSelector);
  // In the middle of the screen, so the label above the field and the message under it both show.
  field.scrollIntoView({ block: 'center' });
  target?.focus({ preventScroll: true });
}

/** What the hook gives back. */
export interface WizardArrival {
  /** Goes on the element over the step row: a new step scrolls to it. */
  stepsRef: RefObject<HTMLDivElement | null>;
  /** Goes on the form, which needs tabIndex -1. */
  formRef: RefObject<HTMLFormElement | null>;
  /** Call after a refused press: the first mistake gets the focus once its message is drawn. */
  showFirstMistake: () => void;
}

/**
 * Watches the open step and the refused presses.
 *
 * @param openIndex - the step that is open now, from 0
 * @returns the two refs and showFirstMistake()
 */
export function useWizardArrival(openIndex: number): WizardArrival {
  const stepsRef = useRef<HTMLDivElement>(null);
  const formRef = useRef<HTMLFormElement>(null);
  const shownIndex = useRef(openIndex);
  // Counted, not a yes or no, so a second refused press moves the focus again.
  const [refusals, setRefusals] = useState(0);

  // Step 1: a new step starts at its top. Not on the first render, where the page starts itself.
  useEffect(() => {
    if (shownIndex.current === openIndex) return;
    shownIndex.current = openIndex;
    stepsRef.current?.scrollIntoView({ block: 'start' });
    formRef.current?.focus({ preventScroll: true });
  }, [openIndex]);

  // Step 2: a refused press goes to the first mistake. After step 1 on purpose: Create may open
  // an earlier step and show its mistake in one go.
  useEffect(() => {
    if (refusals === 0 || formRef.current === null) return;
    focusFirstMistake(formRef.current);
  }, [refusals]);

  return { stepsRef, formRef, showFirstMistake: () => setRefusals((count) => count + 1) };
}
