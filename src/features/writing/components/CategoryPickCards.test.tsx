/**
 * Tests for CategoryPickCards: the four category cards of a new story are one choice, picked with
 * the mouse or with the arrow keys (story S1-E3-23).
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { useState } from 'react';
import { describe, expect, it } from 'vitest';

import type { StoryCategory } from '../api/stories';

import { CategoryPickCards } from './CategoryPickCards';

const categories = ['fiction', 'nonfiction_essays', 'poetry', 'plays'].map(
  (slug) => ({ slug }) as StoryCategory,
);

/** The cards with a value of their own, as the form keeps it. */
function TestCards({ start = '' }: { start?: string }) {
  const [value, setValue] = useState(start);
  return (
    <>
      <h2 id="cards-heading">What are you writing?</h2>
      <CategoryPickCards
        headingId="cards-heading"
        categories={categories}
        value={value}
        onChange={setValue}
        errorMessage={undefined}
      />
    </>
  );
}

/** Every card, in the page's order. */
const cards = () => screen.getAllByRole('radio');

describe('CategoryPickCards', () => {
  it('starts with nothing picked, no check to see, and one card for the Tab key', () => {
    render(<TestCards />);
    expect(screen.getByRole('radiogroup')).toHaveAccessibleName('What are you writing?');
    expect(cards().map((card) => card.getAttribute('aria-checked'))).toEqual(
      Array(4).fill('false'),
    );
    expect(cards().map((card) => card.tabIndex)).toEqual([0, -1, -1, -1]);
    expect(document.querySelectorAll('[aria-hidden="true"].invisible')).toHaveLength(4);
  });

  it('picks the next card with the arrow keys, round from the last to the first', () => {
    render(<TestCards start="plays" />);
    const [first, second, , last] = cards();
    expect(last).toBeChecked();
    fireEvent.keyDown(last as HTMLElement, { key: 'ArrowRight' });
    expect(first).toBeChecked();
    expect(first).toHaveFocus();
    fireEvent.keyDown(first as HTMLElement, { key: 'ArrowDown' });
    expect(second).toBeChecked();
    expect(last).not.toBeChecked();
  });
});
