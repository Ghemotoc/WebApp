/**
 * Unit tests for the looks (bundle G2 THEMES): which themes there are, and what this device
 * remembers. Who runs it: `npm test` (Vitest, in a browser-like page).
 */
import { afterEach, describe, expect, it } from 'vitest';

import {
  LOOK_CHOICE_STORAGE_KEY,
  SHOWN_LOOK_STORAGE_KEY,
  applyLook,
  isLookPickerOn,
  isYearRoundLook,
  lookToShow,
  readStoredLookChoice,
  saveStoredLookChoice,
} from './looks';

afterEach(() => {
  window.localStorage.clear();
  delete document.documentElement.dataset.look;
});

describe('isYearRoundLook', () => {
  it('knows the six themes and nothing else, the retired seasonal looks included', () => {
    expect(isYearRoundLook('tmc')).toBe(true);
    expect(isYearRoundLook('autumn')).toBe(false);
    expect(isYearRoundLook('night')).toBe(false);
  });
});

describe('the choice on this device', () => {
  it('starts on Lilac mist', () => {
    expect(readStoredLookChoice()).toEqual({ look: 'lilac' });
  });

  it('remembers a saved choice', () => {
    expect(saveStoredLookChoice({ look: 'seaglass' })).toBe(true);
    expect(readStoredLookChoice()).toEqual({ look: 'seaglass' });
  });

  it('keeps the theme of a choice saved while the seasonal switch still existed', () => {
    window.localStorage.setItem(
      LOOK_CHOICE_STORAGE_KEY,
      JSON.stringify({ look: 'sorbet', isSeasonalOn: true }),
    );
    expect(readStoredLookChoice()).toEqual({ look: 'sorbet' });
  });

  it('ignores a damaged value', () => {
    window.localStorage.setItem(LOOK_CHOICE_STORAGE_KEY, '{not json');
    expect(readStoredLookChoice()).toEqual({ look: 'lilac' });
  });

  it('shows the main look on the page while the picker is off, and remembers it for the next first paint', () => {
    // NEWLOOK-1a: a member who picked Pistachio sees the main look until the new themes come.
    applyLook('pistachio');
    expect(document.documentElement.dataset.look).toBe('lilac');
    expect(window.localStorage.getItem(SHOWN_LOOK_STORAGE_KEY)).toBe('lilac');
  });

  it('draws a picked look again once the picker is back on', () => {
    expect(lookToShow('pistachio')).toBe(isLookPickerOn ? 'pistachio' : 'lilac');
    expect(lookToShow('lilac')).toBe('lilac');
  });
});
