/**
 * Tests for HelpNotePicker and HelpGroupField (S1-E20-04): the note takes three different pages or
 * none, and a page's group is chosen from the six with its name in the language being written.
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import type { HelpPlacesState } from '../../hooks/useHelpPlaces';

import { HelpGroupField } from './HelpGroupField';
import { HelpNotePicker } from './HelpNotePicker';

/** The places with one thing changed. */
function placesWith(changes: Partial<HelpPlacesState>): HelpPlacesState {
  return {
    groups: [
      { key: 'start', names: { en: 'Start here', ro: 'Începe aici' } },
      { key: 'write', names: { en: 'Write', ro: 'Scrie' } },
    ],
    groupOf: {},
    note: [],
    loadFailed: false,
    setGroup: vi.fn(),
    setNote: vi.fn(),
    isSaving: false,
    saved: null,
    failed: null,
    ...changes,
  };
}

const pages = ['one', 'two', 'three'].map((key) => ({ key, title: `Page ${key}` }));
const saveButton = () => screen.getByRole('button', { name: 'help.places.note.save' });
/** Chooses a page in one of the three fields. */
function pick(field: number, key: string) {
  const fields = screen.getAllByRole('combobox');
  fireEvent.change(fields[field - 1] as HTMLElement, { target: { value: key } });
}

describe('HelpNotePicker', () => {
  it('saves three different pages in their order', () => {
    const places = placesWith({});
    render(<HelpNotePicker places={places} pages={pages} />);
    pick(1, 'two');
    expect(saveButton()).toBeDisabled();
    expect(screen.getByText('help.places.note.incomplete')).toBeVisible();
    pick(2, 'one');
    pick(3, 'three');
    fireEvent.click(saveButton());
    expect(places.setNote).toHaveBeenCalledWith(['two', 'one', 'three']);
  });

  it('refuses the same page twice', () => {
    render(<HelpNotePicker places={placesWith({ note: ['one', 'two', 'three'] })} pages={pages} />);
    pick(3, 'one');
    expect(saveButton()).toBeDisabled();
  });

  it('hides the note when the three fields are empty', () => {
    const places = placesWith({ note: ['one', 'two', 'three'] });
    render(<HelpNotePicker places={places} pages={pages} />);
    for (const field of [1, 2, 3]) pick(field, '');
    fireEvent.click(saveButton());
    expect(places.setNote).toHaveBeenCalledWith([]);
  });

  it('says it when the note was not saved', () => {
    render(<HelpNotePicker places={placesWith({ failed: 'note' })} pages={pages} />);
    expect(screen.getByText('help.places.failed')).toBeVisible();
  });
});

describe('HelpGroupField', () => {
  it('passes on the group and its name in the language being written', () => {
    const onChoose = vi.fn();
    render(
      <HelpGroupField
        places={placesWith({})}
        language="ro"
        isNewPage={false}
        chosen="start"
        onChoose={onChoose}
      />,
    );
    fireEvent.change(screen.getByRole('combobox'), { target: { value: 'write' } });
    expect(onChoose).toHaveBeenCalledWith('write', 'Scrie');
  });
});
