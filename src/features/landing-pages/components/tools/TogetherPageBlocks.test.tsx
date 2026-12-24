/**
 * Tests for the blocks S1-E11-95 added to the product pages: the story lines with their comments,
 * the two lists, and the lock and flag pictures of a card.
 * Calls: LandingPageView through renderWithProviders, so the lazy chunks load as for a visitor.
 */
import { fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from '../LandingPageView';

/** One block with the same words in both languages. */
function block(kind: LandingBlock['kind'], words: Record<string, string>, shared = {}) {
  return { id: `together-${kind}`, kind, ...shared, en: words, ro: words } satisfies LandingBlock;
}

/** The page's blocks, shortened. */
const blocks: LandingBlock[] = [
  block(
    'hero',
    { title: 'Line by line', button_label: 'Join free' },
    { showcase: 'tool', tint: 'pink', link: '/forums' },
  ),
  block('try_comments', {
    heading: 'The Salt Mine Choir',
    talk_lines:
      '# Mara counted.\n@bookfox | Nice touch.\n# Fourteen.\n# One more. | open\n@teo_ink | Twice.\n> @inkwolf | Chapter 3 knows.',
    note: 'No comment here yet.',
  }),
  block('two_lists', {
    heading: 'Forums and spaces',
    left_title: 'Talk in the forums',
    left_lines: 'Swap chapters | Feedback\nA villain | Craft',
    left_link: 'See the forums | /forums',
    right_title: 'Start a space',
    right_lines: 'One story | Its readers\nOne habit | A poem',
    right_link: 'See how spaces work | https://example.com',
  }),
  block('picture_cards', {
    heading: 'Feedback',
    cards: 'Block | No comments. | lock | Blocked | green\nReport | Read. | flag | Send it | pink',
  }),
];

/** Draws the page as a visitor sees it. */
function drawPage() {
  return renderWithProviders(
    <MemoryRouter>
      <LandingPageView
        content={{ theme: 'plum', blocks }}
        language="en"
        hasEnded={false}
        pageType="information"
        extras={{ pictures: {}, featured: null, reminder: null }}
      />
    </MemoryRouter>,
    'en',
  );
}

describe('the Together page', () => {
  it('opens on the marked line and shows the comments of the line that is pressed', async () => {
    drawPage();
    const box = within(await screen.findByRole('region', { name: 'The Salt Mine Choir' }));
    const marked = box.getByRole('button', { name: /^One more\. 2 comments$/ });
    expect(marked).toHaveAttribute('aria-pressed', 'true');
    expect(box.getByText('Chapter 3 knows.')).toBeVisible();
    fireEvent.click(box.getByRole('button', { name: /^Mara counted\. 1 comment$/ }));
    expect(marked).toHaveAttribute('aria-pressed', 'false');
    expect(box.getByText('Nice touch.')).toBeVisible();
    expect(box.queryByText('Chapter 3 knows.')).toBeNull();
  });

  it('says so when a line has no comment', async () => {
    drawPage();
    const box = within(await screen.findByRole('region', { name: 'The Salt Mine Choir' }));
    fireEvent.click(box.getByRole('button', { name: 'Fourteen.' }));
    expect(box.getByText('No comment here yet.')).toBeVisible();
  });

  it('links each list to a page of ours, never to another site', async () => {
    drawPage();
    const lists = within(await screen.findByRole('region', { name: 'Forums and spaces' }));
    expect(lists.getAllByRole('listitem')).toHaveLength(4);
    expect(lists.getByRole('link', { name: 'See the forums' })).toHaveAttribute('href', '/forums');
    expect(lists.queryByRole('link', { name: 'See how spaces work' })).toBeNull();
  });

  it('draws the padlock and the flag with their words', async () => {
    drawPage();
    expect(await screen.findByText('Blocked')).toBeVisible();
    expect(screen.getByText('Send it')).toBeVisible();
  });
});
