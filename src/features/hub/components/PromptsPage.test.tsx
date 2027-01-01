/**
 * Tests for the writing prompts page while prompts have no stories (S1-E20-02, board
 * R4-SmallNumbers): this week's prompt stands on top with its button, and a link goes to the
 * earlier ones.
 *
 * Who runs it: `npm test`. What it calls: PromptsPage, with its data replaced.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { PromptOnPage } from '../api/promptsPage';

import { PromptsPage } from './PromptsPage';

const page = vi.hoisted(() => ({ prompts: [] as unknown[] }));
vi.mock('../hooks/usePromptsPage', () => ({
  usePromptsPage: () => ({ data: page.prompts, isError: false }),
}));

/** A weekly prompt without stories. */
function prompt(promptId: string, tagName: string, isCurrent: boolean): PromptOnPage {
  return {
    promptId,
    kind: 'weekly',
    words: `Words of ${tagName}`,
    wordsLanguage: 'en',
    tagName,
    startsOn: '2027-01-04',
    endsOn: '2027-01-10',
    isCurrent,
    campaignSlug: null,
    total: 0,
    stories: [],
  };
}

/** Draws the page in English. */
function draw() {
  renderWithProviders(
    <MemoryRouter>
      <PromptsPage />
    </MemoryRouter>,
    'en',
  );
}

describe('the prompts page without stories', () => {
  beforeEach(() => {
    page.prompts = [prompt('one', 'The last train', true), prompt('two', 'A wrong key', false)];
  });

  it('puts the prompt of this week first, with its button and one line', () => {
    draw();
    const week = screen.getByRole('region', { name: 'The last train' });
    expect(week).toHaveTextContent('The prompt of this week');
    expect(week).toHaveTextContent('The first story from this prompt shows here.');
    expect(screen.getAllByRole('link', { name: /^Write from this prompt/ })[0]).toHaveAttribute(
      'href',
      expect.stringContaining('one'),
    );
  });

  it('links to the earlier prompts, which stand under a heading of their own', () => {
    draw();
    expect(screen.getByRole('link', { name: 'Earlier prompts' })).toHaveAttribute(
      'href',
      '/#earlier-prompts',
    );
    expect(screen.getByRole('heading', { name: 'Earlier prompts' })).toHaveAttribute(
      'id',
      'earlier-prompts',
    );
  });

  it('has neither the link nor the heading before a prompt is over', () => {
    page.prompts = [prompt('one', 'The last train', true)];
    draw();
    expect(screen.queryByText('Earlier prompts')).not.toBeInTheDocument();
  });
});
