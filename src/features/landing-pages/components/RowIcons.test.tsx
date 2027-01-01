/**
 * Tests for the icons beside the rows of the public pages (S1-E20-25): the names a page keeps, and
 * that a screen reader hears the same words as before.
 * Calls: parseRowIcons, FactsTableBlock, TwoListsBlock and the staff fields through renderWithProviders.
 */
import { fireEvent, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { parseRowIcons } from '@/lib/place-icons';
import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { BlockSharedFields } from './staff/BlockSharedFields';
import { FactsTableBlock } from './TermBlocks';
import { TwoListsBlock } from './tools/TwoListsBlock';

const facts: LandingBlock = {
  id: 'facts',
  kind: 'facts_table',
  row_icons: 'tag, rocket, globe',
  en: {
    heading: 'What a principal asks first',
    entries: [
      { title: 'Price', body: 'Per school.' },
      { title: 'Ads', body: 'None.' },
      { title: 'Countries', body: 'Any.' },
    ],
  },
  ro: {},
};

const lists: LandingBlock = {
  id: 'lists',
  kind: 'two_lists',
  row_icons: 'chats_circle, users_three',
  en: {
    heading: 'Forums and spaces',
    left_title: 'Talk in the forums',
    left_lines: 'Swap chapters | Feedback',
    left_link: 'See the forums | /forums',
    right_title: 'Start a space',
    right_lines: 'One story | Its readers',
    right_link: 'See how spaces work | /c/book-clubs',
  },
  ro: {},
};

describe('icons beside rows', () => {
  it('leaves the place of an unknown name empty, so no row gets the icon of another', () => {
    expect(parseRowIcons('tag, rocket,globe')).toEqual(['tag', undefined, 'globe']);
    expect(parseRowIcons(' ')).toEqual([]);
    expect(parseRowIcons(undefined)).toEqual([]);
  });

  it('draws one beside each known fact, hidden from screen readers', () => {
    const { container } = renderWithProviders(
      <FactsTableBlock block={facts} language="en" />,
      'en',
    );

    expect(screen.getAllByRole('term').map((term) => term.textContent)).toEqual([
      'Price',
      'Ads',
      'Countries',
    ]);
    const icons = container.querySelectorAll('dt svg');
    expect(icons).toHaveLength(2);
    icons.forEach((icon) => {
      expect(icon).toHaveAttribute('aria-hidden', 'true');
    });
  });

  it('draws none when the block names none', () => {
    const { container } = renderWithProviders(
      <FactsTableBlock block={{ ...facts, row_icons: undefined }} language="en" />,
      'en',
    );
    expect(container.querySelector('svg')).toBeNull();
  });

  it('draws one beside the name of each list, and the name stays the same', () => {
    renderWithProviders(
      <MemoryRouter>
        <TwoListsBlock block={lists} language="en" />
      </MemoryRouter>,
      'en',
    );
    for (const name of ['Talk in the forums', 'Start a space']) {
      const heading = screen.getByRole('heading', { level: 3, name });
      expect(heading.querySelectorAll('svg')).toHaveLength(1);
    }
  });

  it('lets staff change them, and says so when a name is unknown', () => {
    const onChange = vi.fn();
    renderWithProviders(
      <BlockSharedFields
        block={facts}
        index={2}
        problems={[{ field: 'blocks.2.row_icons', problem: 'unknown', detail: null }]}
        onChange={onChange}
      />,
      'en',
    );

    const field = screen.getByLabelText('Icons of the rows');
    expect(field).toHaveAttribute('aria-invalid', 'true');
    fireEvent.change(field, { target: { value: 'tag, lock, globe' } });
    expect(onChange).toHaveBeenCalledWith({ ...facts, row_icons: 'tag, lock, globe' });
  });
});
