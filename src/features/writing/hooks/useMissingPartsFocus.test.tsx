/**
 * Tests for useMissingPartsFocus (COOK-QA): a refused publish leaves the dialog and lands on the
 * list of what is missing, every time.
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { useState } from 'react';
import { describe, expect, it } from 'vitest';

import { MissingPartsList } from '../components/MissingPartsList';

import { useMissingPartsFocus } from './useMissingPartsFocus';

/** A page with a dialog's Publish button and the list behind it, as in the editor. */
function EditorWithDialog({ parts }: { parts: string[] }) {
  const [isDialogOpen, setDialogOpen] = useState(true);
  const showMissingParts = useMissingPartsFocus(() => setDialogOpen(false));
  return (
    <>
      <MissingPartsList title="Before publishing, fill in:" parts={parts} />
      <button onClick={() => setDialogOpen(true)}>Open the dialog</button>
      {isDialogOpen && <button onClick={showMissingParts}>Publish chapter 1</button>}
    </>
  );
}

/** The list as a whole, which takes the focus. */
function missingList(): HTMLElement | null {
  return document.getElementById('missing-parts');
}

describe('useMissingPartsFocus', () => {
  it('closes the dialog and moves focus to the list of what is missing', () => {
    render(<EditorWithDialog parts={['Serves']} />);
    fireEvent.click(screen.getByRole('button', { name: 'Publish chapter 1' }));
    expect(screen.queryByRole('button', { name: 'Publish chapter 1' })).toBeNull();
    expect(missingList()).toHaveFocus();
  });

  it('does it again after a second refused publish', () => {
    render(<EditorWithDialog parts={['Serves']} />);
    fireEvent.click(screen.getByRole('button', { name: 'Publish chapter 1' }));
    screen.getByRole('button', { name: 'Open the dialog' }).focus();
    fireEvent.click(screen.getByRole('button', { name: 'Open the dialog' }));
    fireEvent.click(screen.getByRole('button', { name: 'Publish chapter 1' }));
    expect(missingList()).toHaveFocus();
  });

  it('takes no focus before a publish is refused', () => {
    render(<EditorWithDialog parts={['Serves']} />);
    expect(document.body).toHaveFocus();
  });
});
