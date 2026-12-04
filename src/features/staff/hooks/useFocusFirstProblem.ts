/**
 * useFocusFirstProblem: after a refused Save or Publish, puts the focus on the first field the
 * server named (story S1-E11-49 criterion 5, STAFF-7: staff forms behave like member forms,
 * design books item 9).
 *
 * The fields already say beside them what is wrong (aria-invalid and the message linked with
 * aria-describedby); this hook moves the focus to the first of them inside the form, so a
 * keyboard or screen reader user lands where the fix is needed instead of hunting for it.
 * Who calls it: PublishControls (the website editors). What it calls: the DOM only.
 */
import { useEffect, useRef } from 'react';

/** The fields a refused form marks: inputs, text areas and drop-downs with aria-invalid. */
const invalidFieldSelector =
  'input[aria-invalid="true"], textarea[aria-invalid="true"], select[aria-invalid="true"]';

/**
 * Finds the first marked field inside a form and focuses it.
 *
 * @param form - the element around the form's fields
 * @returns true when a field took the focus
 */
export function focusFirstInvalidField(form: HTMLElement | null): boolean {
  // Step 1: no form on the page yet, nothing to do.
  if (form === null) return false;
  // Step 2: the first field in reading order that says it has a problem.
  const field = form.querySelector<HTMLElement>(invalidFieldSelector);
  if (field === null) return false;
  field.focus();
  return true;
}

/**
 * The element that holds a form's fields, seen from an element inside it: the nearest ancestor
 * marked data-editor-form, or else the element's parent.
 *
 * @param inside - an element inside the form, such as its publish block
 * @returns the form's element, or null
 */
function formAround(inside: HTMLElement | null): HTMLElement | null {
  if (inside === null) return null;
  return inside.closest<HTMLElement>('[data-editor-form]') ?? inside.parentElement;
}

/**
 * Watches a refusal and, each time a new one arrives, focuses the first field it marked.
 *
 * @param refusal - the editor's latest refusal (null when there is none); a new object is a new
 *   refusal
 * @returns a ref to put on an element inside the form (the publish block); the search covers the
 *   nearest data-editor-form around it, or else its parent
 */
export function useFocusFirstProblem<Refusal>(refusal: Refusal | null) {
  const insideRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    // Only a refusal moves the focus; a success or a fresh form leaves it where it is.
    if (refusal === null) return;
    focusFirstInvalidField(formAround(insideRef.current));
  }, [refusal]);
  return insideRef;
}
