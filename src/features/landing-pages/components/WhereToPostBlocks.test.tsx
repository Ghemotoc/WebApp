/**
 * Tests for the blocks of the page "Where to post your writing online" (S1-E20-22): the hero with
 * the card of a writer's choice, the cards with an icon, the facts table on a tint and their rows
 * on phones.
 * Calls: LandingPageView through renderWithProviders, as a visitor gets the page.
 */
import { fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { afterEach, describe, expect, it, vi } from 'vitest';

import writing from '@/locales/en/writing.json';
import type { LandingContent } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { parseIconCards } from '../lib/iconCardLines';

import { LandingPageView } from './LandingPageView';

/** The same words in both languages, for the fields a test doesn't compare. */
function bothLanguages<Words>(words: Words) {
  return { en: words, ro: words };
}

/** The page's content, with the names of the three choices. */
const pageWith = (choices: string): LandingContent => ({
  theme: 'plum',
  blocks: [
    {
      id: 'hero',
      kind: 'hero',
      showcase: 'who_can_read',
      tint: 'green',
      link: '/write/new',
      ...bothLanguages({
        title: 'Where to post',
        button_label: 'Start a story',
        showcase_title: 'Who can read it',
        showcase_lines: choices,
        showcase_text: 'Found in search.',
        showcase_alt: 'Public is picked.',
      }),
    },
    {
      id: 'checks',
      kind: 'icon_cards',
      ...bothLanguages({
        heading: 'Four things to check',
        body: 'Here too.',
        icon_lines:
          'Is it yours? | Look for one word. | key\nWho can open it? | Not an aunt. | eye',
      }),
    },
    {
      id: 'here',
      kind: 'facts_table',
      tint: 'lilac',
      ...bothLanguages({
        heading: 'How it works',
        entries: [
          { title: 'Cost', body: 'Posting is free.' },
          { title: 'Deleting', body: 'Delete a story any day.' },
        ],
      }),
    },
    {
      id: 'kinds',
      kind: 'icon_cards',
      heading_hidden: true,
      ...bothLanguages({
        heading: 'Poems and plays',
        icon_lines:
          'Poems? | Here too. | text_lines | pink | Poetry swaps > /forums/poetry-swaps\nPlays? | Here as well. | members | yellow | Plays > /c/plays',
      }),
    },
  ],
});

/** Shows the page in English. */
function showPage(choices = 'Public\nUnlisted\nPrivate') {
  return renderWithProviders(
    <MemoryRouter>
      <LandingPageView
        content={pageWith(choices)}
        language="en"
        hasEnded={false}
        pageType="information"
        extras={{ pictures: {}, featured: null, reminder: null }}
      />
    </MemoryRouter>,
    'en',
  );
}

/** Makes the browser answer as a phone does. */
function usePhone() {
  vi.stubGlobal('matchMedia', (query: string) => ({
    matches: true,
    media: query,
    addEventListener: () => undefined,
    removeEventListener: () => undefined,
  }));
}

describe('the blocks of the page on where to post', () => {
  afterEach(() => vi.unstubAllGlobals());

  it('starts on Public, and says who could read the story for each choice', async () => {
    showPage();
    const choices = await screen.findByRole('radiogroup', { name: 'Who can read it' });
    expect(within(choices).getByRole('radio', { name: 'Public' })).toBeChecked();
    expect(choices).toHaveAccessibleDescription('Found in search.');
    fireEvent.click(within(choices).getByRole('radio', { name: 'Unlisted' }));
    expect(choices).toHaveAccessibleDescription(writing.visibility.hints.unlisted);
    fireEvent.keyDown(document.activeElement ?? choices, { key: 'ArrowRight' });
    expect(within(choices).getByRole('radio', { name: 'Private' })).toHaveFocus();
    expect(choices).toHaveAccessibleDescription(writing.visibility.hints.private);
    // The arrow goes round to the first choice, with the words staff wrote.
    fireEvent.keyDown(document.activeElement ?? choices, { key: 'ArrowRight' });
    expect(choices).toHaveAccessibleDescription('Found in search.');
  });

  it('leaves out a choice that has no name yet', async () => {
    showPage('Public\nUnlisted');
    const choices = await screen.findByRole('radiogroup', { name: 'Who can read it' });
    expect(within(choices).getAllByRole('radio')).toHaveLength(2);
  });

  it('shows every card open on a wide screen, and keeps a hidden heading for screen readers', async () => {
    const { container } = showPage();
    expect(
      await screen.findByRole('heading', { name: 'Who can open it?', level: 3 }),
    ).toBeVisible();
    expect(container.querySelector('details')).toBeNull();
    expect(
      screen.getByRole('heading', { name: 'Poems and plays', level: 2 }).parentElement,
    ).toHaveClass('sr-only');
    expect(screen.getByRole('link', { name: 'Plays' })).toHaveAttribute('href', '/c/plays');
    expect(screen.getByText('Posting is free.').tagName).toBe('DD');
  });

  it('folds the cards and the facts into rows on a phone, the first of a titled list open', async () => {
    usePhone();
    const { container } = showPage();
    await screen.findByRole('heading', { name: 'How it works' });
    const open = [...container.querySelectorAll('details')].map((row) => row.open);
    expect(open).toEqual([true, false, true, false, false, false]);
  });
});

describe('parseIconCards', () => {
  it('reads the title, the words, the icon, the tint and the links', () => {
    expect(parseIconCards('Poems | Here. | chat | sky | One > /c/one ; Two > /c/two')).toEqual([
      {
        title: 'Poems',
        words: 'Here.',
        icon: 'chat',
        tint: 'sky',
        links: [
          { name: 'One', address: '/c/one' },
          { name: 'Two', address: '/c/two' },
        ],
      },
    ]);
  });

  it('leaves out a card with an unknown icon and a link to another site', () => {
    const cards = parseIconCards(
      'Poems | Here. | rocket\nPlays | Here. | tag | | Away > https://other.test ; Away > //other.test',
    );
    expect(cards).toEqual([
      { title: 'Plays', words: 'Here.', icon: 'tag', tint: undefined, links: [] },
    ]);
  });
});
