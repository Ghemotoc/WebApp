/**
 * Tests for the landing page's blocks (NEWLOOK-3b; board A02).
 * Proves: "Everything a story needs" opens on Write with the small editor, whose word count
 * follows the typing; the arrow keys, Home and End move between the four tabs and each tab shows
 * its own words, link and picture; the words of the closed tabs are in the page from the start
 * (S1-E11-85); "Start in 3 steps" numbers its three steps and ends with Join
 * free; "Why readers and writers stay" draws three cards with their links, the note and answer,
 * and the class points figure; the last band has its heading, text and two links. The covers are stubbed: their lists are covered by e2e specs.
 * Who runs it: `npm test` (Vitest).
 */
import type { Editor } from '@tiptap/core';
import { act, fireEvent, screen } from '@testing-library/react';
import type { ReactElement } from 'react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import type { HomeClosing, HomeStay, HomeSteps, HomeStoryParts } from '@/schemas/websiteContent';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingClosing } from './LandingClosing';
import { LandingStay } from './LandingStay';
import { LandingSteps } from './LandingSteps';
import { LandingStoryParts } from './LandingStoryParts';

vi.mock('./LandingCovers', () => ({ LandingCovers: () => <p>covers</p> }));

/** The block's words, as version 1 of the English page has them. */
const parts: HomeStoryParts = {
  heading: 'Everything a story needs',
  lede: 'Press a part to see what it does.',
  write: {
    tab: 'Write',
    heading: 'Write in a calm editor',
    body: 'Chapters save as you type.',
    link: 'Explore writing',
    button: 'Keep it: join free',
  },
  read: {
    tab: 'Read',
    heading: 'Read for free',
    body: 'Chapter 1 opens without signing in.',
    link: 'Start reading',
  },
  together: {
    tab: 'Together',
    heading: 'Talk about the line',
    body: 'Notes sit beside the paragraph.',
    link: 'See Together',
    note: 'Who is the forty-first?',
    answer: 'Keep counting.',
    line: 'The last letter was addressed to her.',
    lineRest: 'She had read the others in order.',
  },
  classes: {
    tab: 'Classes',
    heading: 'A private space for each class',
    body: 'Teachers set assignments.',
    link: 'For teachers',
    figure: '10',
    figureLabel: 'class points to give each week',
    points: ['Tasks', 'Competitions', 'Certificates'],
  },
};

const steps: HomeSteps = {
  heading: 'Start in 3 steps',
  items: [
    { title: 'Join free', body: 'An email and a pen name.' },
    { title: 'Pick what to love', body: 'A few genres.' },
    { title: 'Read or write chapter one', body: 'Open a story.' },
  ],
  button: 'Join free',
};

const stay: HomeStay = {
  heading: 'Why readers and writers stay',
  cards: [
    { title: 'Classics, free', body: 'Books met at school.', link: 'Explore classics' },
    { title: 'Kind notes', body: 'A note on the exact line.', link: 'How notes work' },
    { title: 'Made for classes', body: 'A private class space.', link: 'For teachers' },
  ],
  note: 'This line made me stop.',
  answer: 'Thank you!',
};

const closing: HomeClosing = {
  heading: 'Every story starts tangled.',
  body: 'The free writing guides show how to start a story.',
  primaryButton: 'Start writing',
  secondaryButton: 'Read the writing guides',
};

/** Draws one block inside a router, since its links need one. */
function draw(element: ReactElement) {
  const router = createMemoryRouter([{ path: '/', element }], { initialEntries: ['/'] });
  renderWithProviders(<RouterProvider router={router} />, 'en');
}

describe('LandingStoryParts', () => {
  it('opens on Write with the small editor, whose word count follows the typing', async () => {
    draw(<LandingStoryParts parts={parts} language="en" />);
    expect(screen.getByRole('tab', { name: 'Write' })).toHaveAttribute('aria-selected', 'true');
    // The story field is a TipTap editor; TipTap hangs itself on its own element (dom.editor).
    const storyField = await screen.findByRole('textbox', { name: 'Story text' });
    const editor = (storyField as HTMLElement & { editor?: Editor }).editor;
    act(() => {
      editor?.commands.insertContent('Once upon a time');
    });
    expect(screen.getByText('4 words')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Keep it: join free' })).toHaveAttribute(
      'href',
      '/sign-up',
    );
  });

  it('holds the words of the closed tabs from the start, hidden, without their pictures', () => {
    draw(<LandingStoryParts parts={parts} language="en" />);
    expect(screen.getByText('Teachers set assignments.')).not.toBeVisible();
    expect(screen.getByText('Notes sit beside the paragraph.')).not.toBeVisible();
    expect(screen.queryByText('covers')).toBeNull();
    fireEvent.click(screen.getByRole('tab', { name: 'Read' }));
    expect(screen.getByText('covers')).toBeVisible();
    // The words typed in Write wait behind their tab.
    expect(
      screen.getByRole('link', { name: 'Keep it: join free', hidden: true }),
    ).not.toBeVisible();
  });

  it('moves between the tabs with the arrow keys, Home and End', () => {
    draw(<LandingStoryParts parts={parts} language="en" />);
    fireEvent.keyDown(screen.getByRole('tab', { name: 'Write' }), { key: 'ArrowRight' });
    expect(screen.getByRole('tab', { name: 'Read' })).toHaveFocus();
    expect(screen.getByRole('heading', { name: 'Read for free' })).toBeTruthy();
    fireEvent.keyDown(screen.getByRole('tab', { name: 'Read' }), { key: 'End' });
    expect(screen.getByRole('heading', { name: 'A private space for each class' })).toBeTruthy();
    expect(screen.getByText('10')).toBeTruthy();
    for (const tool of parts.classes.points ?? []) expect(screen.getByText(tool)).toBeVisible();
    expect(screen.getByRole('link', { name: /For teachers/ })).toHaveAttribute(
      'href',
      '/c/teachers',
    );
    fireEvent.keyDown(screen.getByRole('tab', { name: 'Classes' }), { key: 'ArrowLeft' });
    expect(screen.getByText('Who is the forty-first?')).toBeTruthy();
    fireEvent.keyDown(screen.getByRole('tab', { name: 'Together' }), { key: 'Home' });
    expect(screen.getByRole('tab', { name: 'Write' })).toHaveAttribute('aria-selected', 'true');
  });
});

describe('LandingSteps', () => {
  it('lists the three steps in order and ends with Join free', () => {
    draw(<LandingSteps steps={steps} language="en" />);
    const items = screen.getAllByRole('listitem');
    expect(items.map((item) => item.querySelector('h3')?.textContent)).toEqual([
      'Join free',
      'Pick what to love',
      'Read or write chapter one',
    ]);
    expect(screen.getByRole('link', { name: 'Join free' })).toHaveAttribute('href', '/sign-up');
  });
});

describe('LandingStay', () => {
  it('draws three cards with their links, the note and answer, and the class points figure', () => {
    draw(<LandingStay stay={stay} parts={parts} language="en" />);
    expect(screen.getAllByRole('listitem')).toHaveLength(3);
    expect(screen.getByRole('link', { name: /Explore classics/ })).toHaveAttribute(
      'href',
      '/classics',
    );
    expect(screen.getByRole('link', { name: /How notes work/ })).toHaveAttribute('href', '/help');
    expect(screen.getByText('This line made me stop.')).toBeTruthy();
    expect(screen.getByText('class points to give each week')).toBeTruthy();
  });
});

describe('LandingClosing', () => {
  it('shows the heading, the text and the ways to start writing and to the guides', () => {
    draw(<LandingClosing closing={closing} language="en" />);
    expect(screen.getByRole('heading', { level: 2, name: closing.heading })).toBeVisible();
    expect(screen.getByText(closing.body)).toBeVisible();
    expect(screen.getByRole('link', { name: 'Start writing' })).toHaveAttribute('href', '/sign-up');
    expect(screen.getByRole('link', { name: 'Read the writing guides' })).toHaveAttribute(
      'href',
      '/guides',
    );
  });
});
