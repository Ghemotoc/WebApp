/**
 * Tests for the Help page's groups, its yellow note and their order (S1-E20-04): the rows are plain
 * links, the order comes from the database, and the note needs three live pages.
 */
import { render, screen, within } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';
import { helpPageContentSchema } from '@/schemas/websiteContent';

import { inHelpOrder, pagesInNote } from '../lib/helpOrder';

import { HelpGroups } from './HelpGroups';
import { HelpNote } from './HelpNote';

/** A live help page; `place` holds what the database adds. */
function helpPage(entryKey: string, section: string, place: Record<string, unknown> = {}) {
  return {
    entryKey,
    marketCode: '',
    languageCode: 'en',
    showFrom: '2027-01-01',
    showUntil: null,
    content: helpPageContentSchema.parse({
      title: `About ${entryKey}`,
      section,
      body: 'Words.',
      ...place,
    }),
  };
}

const block = helpPage('block', 'Account', { group: 'account', order: 204, notePlace: 2 });
const start = helpPage('start', 'Start here', { group: 'start', order: 101, notePlace: 1 });
const plans = helpPage('plans', 'Start here', { group: 'start', order: 104, notePlace: 3 });
const unplaced = helpPage('new-page', 'Something new');

describe('Help in six groups (S1-E20-04)', () => {
  it('puts the pages in the order of the groups, and a page in no group last', () => {
    const order = inHelpOrder([unplaced, block, plans, start]).map((page) => page.entryKey);
    expect(order).toEqual(['start', 'plans', 'block', 'new-page']);
  });

  it('shows a box for each group with a plain link for each page', () => {
    render(
      <MemoryRouter>
        <HelpGroups pages={inHelpOrder([unplaced, block, plans, start])} />
      </MemoryRouter>,
    );
    const names = screen
      .getAllByRole('heading', { level: 2 })
      .map((heading) => heading.textContent);
    expect(names).toEqual(['Start here', 'Account', 'Something new']);
    const firstBox = screen.getByRole('region', { name: 'Start here' });
    const links = within(firstBox).getAllByRole('link');
    expect(links.map((link) => link.getAttribute('href'))).toEqual(['/help/start', '/help/plans']);
  });

  it('shows the three pages of the note in the order that staff chose', () => {
    render(
      <I18nextProvider i18n={createI18n('en')}>
        <MemoryRouter>
          <HelpNote pages={pagesInNote([plans, block, start])} />
        </MemoryRouter>
      </I18nextProvider>,
    );
    expect(screen.getByRole('region', { name: 'Asked most this week' })).toBeVisible();
    const links = screen.getAllByRole('link').map((link) => link.textContent);
    expect(links).toEqual(['About start', 'About block', 'About plans']);
  });

  it('has no note when one of the three pages is missing', () => {
    expect(pagesInNote([plans, start, unplaced])).toEqual([]);
  });

  it('keeps a page whose group this version of the site does not know', () => {
    const later = helpPage('later', 'A later group', { group: 'a_later_group', order: 701 });
    expect(later.content.group).toBeUndefined();
  });
});
