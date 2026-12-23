/**
 * Where the writer lands in the new story form: at the top of a new step, and on the first field
 * with a mistake after a refused press (S1-E3-19).
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { useState } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { useWizardArrival } from './useWizardArrival';

/** A two-step form: a group of buttons, then a text field, each wrong when hasMistake is on. */
function TestWizard() {
  const [openIndex, setOpenIndex] = useState(0);
  const [hasMistake, setHasMistake] = useState(false);
  const { stepsRef, formRef, showFirstMistake } = useWizardArrival(openIndex);
  return (
    <>
      <div ref={stepsRef}>Steps</div>
      <form ref={formRef} tabIndex={-1} aria-label={`Step ${openIndex + 1}`}>
        {openIndex === 0 ? (
          <div data-invalid={hasMistake ? true : undefined}>
            <button type="button">Fiction</button>
          </div>
        ) : (
          <input aria-label="Title" aria-invalid={hasMistake} />
        )}
      </form>
      <button type="button" onClick={() => setOpenIndex(1)}>
        Next
      </button>
      <button
        type="button"
        onClick={() => {
          setHasMistake(true);
          showFirstMistake();
        }}
      >
        Refused
      </button>
    </>
  );
}

describe('useWizardArrival', () => {
  const scrollIntoView = vi.fn();

  beforeEach(() => {
    scrollIntoView.mockClear();
    Element.prototype.scrollIntoView = scrollIntoView;
  });

  it('leaves the page alone when the form first opens', () => {
    render(<TestWizard />);
    expect(scrollIntoView).not.toHaveBeenCalled();
    expect(document.body).toHaveFocus();
  });

  it('starts a new step at the step row, with the focus on the form', () => {
    render(<TestWizard />);
    fireEvent.click(screen.getByRole('button', { name: 'Next' }));
    expect(scrollIntoView.mock.contexts).toEqual([screen.getByText('Steps')]);
    expect(screen.getByRole('form', { name: 'Step 2' })).toHaveFocus();
  });

  it('takes a refused press to the first control of a group with a mistake', () => {
    render(<TestWizard />);
    fireEvent.click(screen.getByRole('button', { name: 'Refused' }));
    expect(screen.getByRole('button', { name: 'Fiction' })).toHaveFocus();
  });

  it('takes every refused press to the field with a mistake, not only the first', () => {
    render(<TestWizard />);
    fireEvent.click(screen.getByRole('button', { name: 'Next' }));
    fireEvent.click(screen.getByRole('button', { name: 'Refused' }));
    expect(screen.getByRole('textbox', { name: 'Title' })).toHaveFocus();
    screen.getByRole('button', { name: 'Refused' }).focus();
    fireEvent.click(screen.getByRole('button', { name: 'Refused' }));
    expect(screen.getByRole('textbox', { name: 'Title' })).toHaveFocus();
  });
});
