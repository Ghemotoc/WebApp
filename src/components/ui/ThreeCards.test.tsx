/**
 * Tests for the three kinds of card (S1-E20-08a): Box, Tint and Row, and the rules each keeps.
 */
import { render, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { BoxCard } from './BoxCard';
import { LinkRows } from './LinkRows';
import { TintCard } from './TintCard';
import { TintCardRow, type TintCardRowItem } from './TintCardRow';

/** One sample invitation. */
function invitation(id: string): TintCardRowItem {
  return { id, title: `Title ${id}`, line: 'One line.', action: <button type="button">Go</button> };
}

describe('BoxCard', () => {
  it('with a title is a region with that name', () => {
    render(<BoxCard title="Forum rules">Talk about the writing.</BoxCard>);
    const region = screen.getByRole('region', { name: 'Forum rules' });
    expect(within(region).getByRole('heading', { level: 2 })).toBeVisible();
    expect(region).toHaveTextContent('Talk about the writing.');
  });

  it('without a title is a plain box with no empty heading', () => {
    render(<BoxCard>Only text.</BoxCard>);
    expect(screen.queryByRole('region')).toBeNull();
    expect(screen.queryByRole('heading')).toBeNull();
  });
});

describe('TintCard', () => {
  it('puts the facts under the title, never above it', () => {
    render(<TintCard tint="sky" {...invitation('A')} fact="Guide · 2 min" />);
    const position = screen
      .getByRole('heading', { level: 3, name: 'Title A' })
      .compareDocumentPosition(screen.getByText('Guide · 2 min'));
    expect(position & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });
});

describe('TintCardRow', () => {
  it('gives each of its three cards another color', () => {
    const { container } = render(
      <TintCardRow cards={[invitation('A'), invitation('B'), invitation('C')]} />,
    );
    expect(screen.getAllByRole('listitem')).toHaveLength(3);
    for (const color of ['bg-card-sky', 'bg-card-yellow', 'bg-card-pink']) {
      expect(container.querySelectorAll(`.${color}`)).toHaveLength(1);
    }
  });
});

describe('LinkRows', () => {
  it('makes the whole row one link, named by its words', () => {
    render(
      <MemoryRouter>
        <LinkRows
          rows={[
            { to: '/help/start', label: 'Start here' },
            { to: '/help/account', label: 'Account', line: 'Name, email and password' },
          ]}
        />
      </MemoryRouter>,
    );
    expect(screen.getByRole('link', { name: 'Start here' })).toHaveAttribute('href', '/help/start');
    expect(screen.getAllByRole('link')).toHaveLength(2);
  });

  it('draws nothing when there are no rows', () => {
    const { container } = render(
      <MemoryRouter>
        <LinkRows rows={[]} />
      </MemoryRouter>,
    );
    expect(container).toBeEmptyDOMElement();
  });
});
