/**
 * Unit tests for focusFirstInvalidField (story S1-E11-49 criterion 5): a refused staff form puts
 * the focus on the first field it marks, in reading order.
 */
import { afterEach, describe, expect, it } from 'vitest';

import { focusFirstInvalidField } from './useFocusFirstProblem';

/** Builds a form in the page from HTML and returns it. */
function formOf(html: string): HTMLElement {
  const form = document.createElement('div');
  form.innerHTML = html;
  document.body.append(form);
  return form;
}

describe('focusFirstInvalidField', () => {
  afterEach(() => {
    document.body.innerHTML = '';
  });

  it('focuses the first field marked aria-invalid, not a later one', () => {
    const form = formOf(`
      <input id="fine" />
      <textarea id="first" aria-invalid="true"></textarea>
      <input id="second" aria-invalid="true" />`);
    expect(focusFirstInvalidField(form)).toBe(true);
    expect(document.activeElement?.id).toBe('first');
  });

  it('leaves the focus where it is when no field is marked', () => {
    const form = formOf('<input id="fine" />');
    expect(focusFirstInvalidField(form)).toBe(false);
    expect(document.activeElement).toBe(document.body);
  });

  it('does nothing when there is no form yet', () => {
    expect(focusFirstInvalidField(null)).toBe(false);
  });
});
