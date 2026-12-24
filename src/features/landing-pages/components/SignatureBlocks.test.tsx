/**
 * Tests for the signature sections of LANDING-FIX-1b (doc tab "Layout: one look per page"):
 * the Write page's three ways, the Together noticeboard and the Classes timeline and facts table.
 * Calls: SignatureBlockView through renderWithProviders.
 */
import { screen, within } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { SignatureBlockView } from './SignatureBlocks';

/** The Write page's three ways, shortened. */
const threeWays: LandingBlock = {
  id: 'write-ways',
  kind: 'three_ways',
  en: {
    heading: 'From notes app to chapter one',
    notes_label: 'In the notes app',
    notes_meta: 'Notes · 23:14',
    editor_label: 'In the editor',
    editor_title: 'Fifteen',
    published_label: 'Published, with a note',
    published_title: 'The Salt Mine Choir · Chapter 1',
    passage: 'Forty. Then, from the deepest gallery, one more.',
    highlight: 'one more.',
    note_by: '@bookfox',
    note: 'Read it twice on the bus.',
  },
  ro: {},
};

/** The Together page's noticeboard, shortened. */
const noticeboard: LandingBlock = {
  id: 'together-board',
  kind: 'noticeboard',
  en: {
    heading: 'Where the talking happens',
    forums_heading: 'Forums for genres, tips and book talk.',
    forums: 'Who is the forty-first voice? | Mystery · chapter 3 spoilers',
    spaces_heading: 'Spaces for one book, series or group.',
    spaces: 'Poetry Tuesday | One group · invite only',
    facts: 'A person reads every report. | Report anything, no account needed.',
  },
  ro: {},
};

/** The Classes page's term and facts. */
const timeline: LandingBlock = {
  id: 'teachers-term',
  kind: 'timeline',
  en: {
    heading: 'One term, four weeks',
    entries: [
      { title: 'Week 1 · Set up the space', body: 'Pupils join with a class code.' },
      { title: 'Week 2 · First assignment', body: 'A due date, and a reminder the day before.' },
    ],
  },
  ro: {},
};

const factsTable: LandingBlock = {
  id: 'teachers-facts',
  kind: 'facts_table',
  en: {
    heading: 'What a head teacher asks first',
    entries: [{ title: 'Price', body: 'Priced per school. Ask for a quote.' }],
  },
  ro: {},
};

describe('SignatureBlockView', () => {
  it('shows one paragraph three ways and marks the words a reader highlighted', () => {
    renderWithProviders(<SignatureBlockView block={threeWays} language="en" />, 'en');
    expect(
      screen.getByRole('heading', { level: 2, name: 'From notes app to chapter one' }),
    ).toBeVisible();
    const ways = screen.getAllByRole('listitem');
    const published = ways[2] as HTMLElement;
    expect(ways).toHaveLength(3);
    expect(within(published).getByText('one more.').tagName).toBe('MARK');
    expect(within(published).getByText('@bookfox')).toBeVisible();
    expect(
      within(published).getByRole('heading', { name: 'Published, with a note' }),
    ).toBeVisible();
  });

  it('gives each sheet its small line, one part at each end (S1-E11-93)', () => {
    renderWithProviders(<SignatureBlockView block={threeWays} language="en" />, 'en');
    const [notes, editor, published] = screen.getAllByRole('listitem') as HTMLElement[];
    expect(within(notes as HTMLElement).getByText('23:14')).toBeVisible();
    // The editor's sheet names the chapter and says it is saved; the last one names both.
    expect(within(editor as HTMLElement).getByText('Chapter 1')).toBeVisible();
    expect(within(editor as HTMLElement).getByText('Saved')).toBeVisible();
    expect(within(published as HTMLElement).getByText('The Salt Mine Choir')).toBeVisible();
  });

  it('pins forum threads and spaces side by side, then the facts', () => {
    renderWithProviders(<SignatureBlockView block={noticeboard} language="en" />, 'en');
    expect(
      screen.getByRole('heading', { level: 2, name: 'Where the talking happens' }),
    ).toBeVisible();
    expect(screen.getByText('Who is the forty-first voice?')).toBeVisible();
    expect(screen.getByText('Poetry Tuesday')).toBeVisible();
    expect(screen.getByText('A person reads every report.')).toBeVisible();
  });

  it('draws the term as numbered weeks with the tag apart from the name', () => {
    renderWithProviders(<SignatureBlockView block={timeline} language="en" />, 'en');
    const weeks = screen.getAllByRole('listitem');
    const firstWeek = weeks[0] as HTMLElement;
    expect(weeks).toHaveLength(2);
    expect(within(firstWeek).getByText('Week 1')).toBeVisible();
    expect(
      within(firstWeek).getByRole('heading', { level: 3, name: 'Set up the space' }),
    ).toBeVisible();
  });

  it('lists the facts table as terms and their answers', () => {
    renderWithProviders(<SignatureBlockView block={factsTable} language="en" />, 'en');
    expect(screen.getByRole('term')).toHaveTextContent('Price');
    expect(screen.getByRole('definition')).toHaveTextContent('Priced per school.');
  });
});
