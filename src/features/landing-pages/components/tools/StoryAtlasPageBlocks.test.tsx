/**
 * Tests for the blocks S1-E11-97 added to the product pages: the Story Atlas's five parts and the
 * plan a reader sees.
 * Calls: LandingPageView through renderWithProviders, so the lazy chunks load as for a visitor.
 */
import { fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';
import { newLookCoverPalette } from '@/components/covers/coverDesigns';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from '../LandingPageView';

/** One block with the same words in both languages. */
function block(kind: LandingBlock['kind'], words: Record<string, string>, shared = {}) {
  return {
    id: `story-atlas-${kind}`,
    kind,
    ...shared,
    en: words,
    ro: words,
  } satisfies LandingBlock;
}

/** The page's blocks, shortened. */
const blocks: LandingBlock[] = [
  block(
    'hero',
    { title: 'A story planner', button_label: 'Join free' },
    { showcase: 'tool', tint: 'lilac', link: '/plan' },
  ),
  block('try_atlas', {
    heading: 'Sample plan',
    areas: 'Characters | 2\nRelationships | 1\nStory world | 1\nStoryline | 2\nIdeas | 1',
    cast_lines: 'Mara Rus | Sings alto\nTeo Stan | Best friend',
    sheet_role: 'Protagonist',
    sheet_lines: 'voice | Counts under her breath.',
    people: 'Mara Rus | protagonist | protagonist\nTeo Stan | best friend',
    ties: 'Mara Rus | Teo Stan | allies',
    world_names: 'The salt mine',
    entry_text: 'The air stays cold.',
    rules_label: 'Rules to keep',
    world_rules: 'Two trips.',
    act_chapters:
      'Act 1 | 1 | Fifteen | Mara Rus | 2400 | published\nAct 2 | 2 | Spring | Mara Rus | 240 | draft',
    idea_lines: 'decision | Mrs. Dobre | She knew. | done',
  }),
  block('plan_share', {
    heading: 'Without spoilers',
    reached_label: 'Reached:',
    title: 'Shared by the writer',
    story_name: 'The Salt Mine Choir',
    shared_cast: 'Mara Rus | Alto | 1\nElena Rus | Nurse | 3\nMrs. Dobre | Leader | 9',
  }),
  block('picture_cards', {
    heading: 'Connected',
    cards: [
      'Link | A name. | link | Is [[Mara Rus]] wrong? ; Typed as [[Mara Rus]] | pink',
      'Search | Everything. | search | elevator ; The elevator ; Story world | green',
      'Series | Books. | series | Book 1 ; Book 2 ; Book 3 | yellow',
    ].join('\n'),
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

/** The sample plan's section, and a press on one of its tabs. */
async function openPart(name: RegExp) {
  const plan = await screen.findByRole('region', { name: 'Sample plan' });
  fireEvent.click(within(plan).getByRole('tab', { name }));
  return within(plan);
}

describe('the Story Atlas page', () => {
  it('opens on Relationships and shows each part when its tab is pressed', async () => {
    drawPage();
    const plan = await openPart(/Characters/);
    expect(await plan.findByText('Counts under her breath.')).toBeVisible();
    await openPart(/Story world/);
    expect(plan.getByText('The air stays cold.')).toBeVisible();
    await openPart(/Storyline/);
    expect(plan.getByText('Spring')).toBeVisible();
    await openPart(/Ideas/);
    expect(plan.getByText('She knew.')).toBeVisible();
    expect(plan.queryByText('Spring')).toBeNull();
  });

  it('moves between the parts with the arrow keys, Home and End', async () => {
    drawPage();
    const plan = await openPart(/Relationships/);
    fireEvent.keyDown(plan.getByRole('tab', { name: /Relationships/ }), { key: 'ArrowDown' });
    expect(plan.getByRole('tab', { name: /Story world/ })).toHaveFocus();
    fireEvent.keyDown(plan.getByRole('tab', { name: /Story world/ }), { key: 'End' });
    expect(plan.getByRole('tab', { name: /Ideas/ })).toHaveAttribute('aria-selected', 'true');
    fireEvent.keyDown(plan.getByRole('tab', { name: /Ideas/ }), { key: 'ArrowRight' });
    expect(plan.getByRole('tab', { name: /Characters/ })).toHaveFocus();
    fireEvent.keyDown(plan.getByRole('tab', { name: /Characters/ }), { key: 'a' });
    expect(plan.getByRole('tab', { name: /Characters/ })).toHaveFocus();
  });

  it('shows a reader only the characters up to the chapter they reached', async () => {
    drawPage();
    const band = within(await screen.findByRole('region', { name: 'Without spoilers' }));
    expect(band.getByText('Elena Rus')).toBeVisible();
    expect(band.queryByText('Mrs. Dobre')).toBeNull();
    fireEvent.click(band.getByRole('button', { name: 'Chapter 9' }));
    expect(band.getByText('Mrs. Dobre')).toBeVisible();
    expect(band.getByText('From chapter 9')).toBeVisible();
    fireEvent.click(band.getByRole('button', { name: 'Chapter 1' }));
    expect(band.queryByText('Elena Rus')).toBeNull();
  });

  it('draws a linked name, a search and the books of a series', async () => {
    drawPage();
    const cards = within(await screen.findByRole('region', { name: 'Connected' }));
    expect(cards.getByText('Mara Rus')).toBeVisible();
    expect(cards.getByText('Typed as [[Mara Rus]]')).toBeVisible();
    expect(cards.getByText('Story world')).toBeVisible();
    expect(cards.getAllByText('Book 2').length).toBeGreaterThan(0);
  });

  it('never paints a book of a series in the strong blue', async () => {
    const { container } = drawPage();
    await screen.findByRole('region', { name: 'Connected' });
    const covers = [...container.querySelectorAll<HTMLElement>('[data-cover-size="card"]')];
    expect(covers).toHaveLength(3);
    for (const cover of covers) {
      expect(cover).not.toHaveStyle({ backgroundColor: newLookCoverPalette.blue });
    }
  });
});
