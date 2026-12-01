/**
 * Unit tests for the "is someone typing?" check behind every page-wide staff key (S1-E11-45 and
 * S1-E11-46; WCAG 2.1.4). Who runs them: Vitest (npm test).
 */
import { describe, expect, it } from 'vitest';

import { isTypingOrInDialog } from './isTypingOrInDialog';

describe('a key pressed while typing', () => {
  it('belongs to a text field, a drop-down or editable text', () => {
    document.body.innerHTML =
      '<input id="a"><select id="b"></select><div contenteditable="true"><p id="c">x</p></div>';
    for (const id of ['a', 'b', 'c']) {
      expect(isTypingOrInDialog(document.getElementById(id))).toBe(true);
    }
  });

  it('belongs to a dialog when pressed inside one', () => {
    document.body.innerHTML = '<div role="dialog"><button id="inside">Close</button></div>';
    expect(isTypingOrInDialog(document.getElementById('inside'))).toBe(true);
  });

  it('belongs to the page on a link or the page itself', () => {
    document.body.innerHTML = '<a id="link" href="/staff">Case</a>';
    expect(isTypingOrInDialog(document.getElementById('link'))).toBe(false);
    expect(isTypingOrInDialog(null)).toBe(false);
  });
});
