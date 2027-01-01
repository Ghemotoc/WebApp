/**
 * Tests for the Plans page's drawn parts (S1-E20-14): the hero with its optional white card, and
 * the comparison, which stays a real table when phones stack its rows.
 * Calls: LandingPageView through renderWithProviders, as a visitor sees the page.
 */
import { screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from './LandingPageView';

/** The Plans hero; without card words, the version that starts on 1 February 2027. */
function plansHero(cardWords = ''): LandingBlock {
  const words = { title: 'Free, Pro and Premium plans', intro: 'Writing is free.' };
  return {
    id: 'plans-hero',
    kind: 'hero',
    showcase: 'words_card',
    en: { ...words, button_label: 'Join free', showcase_text: cardWords },
    ro: { ...words, button_label: 'Înscrie-te gratuit', showcase_text: cardWords },
  };
}

const tableWords = {
  heading: 'Compare the plans',
  columns: 'Free | Free now\nPro | Not open yet\nPremium | Not open yet',
  rows: '# Writing\nStories | As many as you like | yes | yes | yes\nEarlier versions | Go back | 30 days | 1 year | no',
};
const plansTable: LandingBlock = {
  id: 'plans-table',
  kind: 'plan_table',
  en: tableWords,
  ro: tableWords,
};

/** Shows a page made of the given blocks, in English. */
function showPage(blocks: LandingBlock[]) {
  renderWithProviders(
    <MemoryRouter>
      <LandingPageView
        content={{ theme: 'plum', blocks }}
        language="en"
        hasEnded={false}
        pageType="landing"
        extras={{ pictures: {}, featured: null, reminder: null }}
      />
    </MemoryRouter>,
    'en',
  );
}

describe('the Plans page hero', () => {
  it('shows the offer in its card, with the marked words in bold', () => {
    showPage([plansHero('Join by 31 January: **Pro is free for 12 months**.')]);
    expect(screen.getByRole('heading', { level: 1 })).toHaveTextContent('Free, Pro and Premium');
    expect(screen.getByText('Pro is free for 12 months').tagName).toBe('B');
  });

  it('keeps the title, the line and the button when the version has no card', () => {
    showPage([plansHero()]);
    expect(screen.getByText('Writing is free.')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Join free' })).toBeInTheDocument();
    expect(screen.queryByText(/31 January/)).not.toBeInTheDocument();
  });
});

describe('the comparison of the plans', () => {
  it('says above the table from when it holds', () => {
    const intro = 'From the day plans open';
    showPage([{ ...plansTable, en: { ...tableWords, intro } }]);
    const line = screen.getByText(intro);
    const table = screen.getByRole('table');
    expect(line.compareDocumentPosition(table)).toBe(Node.DOCUMENT_POSITION_FOLLOWING);
  });

  it('is a table whose rows and columns have names', () => {
    showPage([plansTable]);
    const table = screen.getByRole('table', { name: 'Compare the plans' });
    expect(within(table).getAllByRole('columnheader')).toHaveLength(4);
    const row = within(table).getByRole('row', { name: /Earlier versions/ });
    const values = within(row).getAllByRole('cell');
    expect(values).toHaveLength(3);
    expect(values[1]).toHaveTextContent('1 year');
    expect(values[2]).toHaveTextContent('Not included');
  });

  it('hides the plan’s name over a value from screen readers, which read the column header', () => {
    showPage([plansTable]);
    const row = screen.getByRole('row', { name: /Stories/ });
    for (const name of within(row).getAllByText(/^(Free|Pro|Premium)$/)) {
      expect(name).toHaveAttribute('aria-hidden', 'true');
    }
  });
});
