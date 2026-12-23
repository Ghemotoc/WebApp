/**
 * After "Keep this one" on the other device's version, a recipe's and a how-to's boxes show that
 * version, so the next save can't bring this device's text back (S1-E3-16).
 */
import { act } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import type { Json } from '@/lib/database.types';
import { renderWithProviders } from '@/test/renderWithProviders';

import type { FieldLayoutState } from '../lib/fieldLayoutSwitching';

import { useHowToFields } from './useHowToFields';
import { useRecipeFields } from './useRecipeFields';

/** A field layout's hook: a recipe's or a how-to's. */
type UseFields = (options: { saved: Json; onChange: () => void }) => FieldLayoutState;

/** Runs the hook inside the app's providers and gives back its latest state. */
function renderFields(useFields: UseFields, onChange: () => void) {
  const latest: { state: FieldLayoutState | null } = { state: null };
  /** Draws nothing; it only runs the hook. */
  function Harness() {
    latest.state = useFields({ saved: null, onChange });
    return null;
  }
  renderWithProviders(<Harness />, 'en');
  return () => {
    if (latest.state === null) throw new Error('The hook has not run yet.');
    return latest.state;
  };
}

describe('the boxes of a field layout after the other version was kept', () => {
  it.each<[string, UseFields]>([
    ['a recipe', useRecipeFields],
    ['a how-to', useHowToFields],
  ])('%s shows the server’s boxes and marks nothing as changed', (_name, useFields) => {
    const onChange = vi.fn();
    const phone = renderFields(useFields, onChange);
    act(() => phone().startFromText('Pasul de pe telefon.'));
    // Another copy of the chapter, saved from the laptop.
    const laptop = renderFields(useFields, vi.fn());
    act(() => laptop().startFromText('Pasul de pe laptop.'));
    onChange.mockClear();

    act(() => phone().load(laptop().readFields()));

    expect(phone().readMarkdown()).toContain('Pasul de pe laptop.');
    expect(phone().readMarkdown()).not.toContain('Pasul de pe telefon.');
    expect(onChange).not.toHaveBeenCalled();
  });
});
