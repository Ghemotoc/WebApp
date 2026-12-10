/**
 * Tests for FactTip, the short fact with its 24 px "i" (canvas Version 41; DoD, tooltip pattern).
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { FactTip } from './FactTip';

/** The dashboard's "Totals only" line, as board D01 draws it. */
function renderTotalsOnly() {
  render(
    <FactTip
      fact="Totals only"
      text="Writers never see who read."
      buttonLabel="About totals only"
    />,
  );
}

describe('FactTip', () => {
  it('keeps the fact on the page and the explanation closed until asked', () => {
    renderTotalsOnly();
    expect(screen.getByText('Totals only')).toBeVisible();
    expect(screen.queryByRole('tooltip')).not.toBeInTheDocument();
  });

  it('opens the explanation on hover and keyboard focus, and the i points at it', () => {
    renderTotalsOnly();
    const button = screen.getByRole('button', { name: 'About totals only' });
    fireEvent.mouseEnter(button);
    const tip = screen.getByRole('tooltip');
    expect(tip).toHaveTextContent('Writers never see who read.');
    expect(button).toHaveAttribute('aria-describedby', tip.id);
    fireEvent.mouseLeave(button);
    fireEvent.focus(button);
    expect(screen.getByRole('tooltip')).toBeVisible();
  });

  it('uses the id a nearby control already points at', () => {
    render(
      <>
        <select aria-label="Ratings up to" aria-describedby="rating-tip" />
        <FactTip
          fact="Hidden by age"
          text="Ratings above the reader’s age never show."
          buttonLabel="About hidden ratings"
          tooltipId="rating-tip"
        />
      </>,
    );
    expect(screen.getByRole('combobox', { name: 'Ratings up to' })).toHaveAccessibleDescription(
      'Ratings above the reader’s age never show.',
    );
  });
});
