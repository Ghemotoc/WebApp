/**
 * Tests for a cookbook's contents on its story page (COOK-4c, board K05): recipes with their
 * total time and diet words, the two filters, the fold after ten rows and a guide book's
 * difficulty column.
 */
import { fireEvent, render, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import type { StoryPageChapter } from '../api/storyPage';
import type { CookbookKind } from '../lib/cookbookContents';
import { cookbookChapter, sundayKitchen } from '../lib/cookbookFixtures';

import CookbookContents from './CookbookContents';

/**
 * Draws the contents in English.
 *
 * @param chapters - the book's chapters (The Sunday Kitchen unless a test gives others)
 * @param kind - recipes or steps
 */
function renderContents(
  chapters: StoryPageChapter[] = sundayKitchen,
  kind: CookbookKind = 'recipes',
) {
  render(
    <AppProviders i18n={createI18n('en')}>
      <MemoryRouter>
        <CookbookContents chapters={chapters} storySlug="the-sunday-kitchen" kind={kind} />
      </MemoryRouter>
    </AppProviders>,
  );
}

/** The recipe names in the table, in order. */
function rowTitles(): string[] {
  return screen.getAllByRole('rowheader').map((cell) => cell.textContent ?? '');
}

describe('CookbookContents', () => {
  it('lists every chapter with its total time and diet words, each a link', async () => {
    renderContents();
    expect(await screen.findByRole('heading', { name: 'Recipes' })).toBeInTheDocument();
    expect(screen.getByText('4 recipes')).toBeInTheDocument();
    const jam = screen.getByRole('row', { name: /Sour cherry jam/ });
    expect(within(jam).getByText('1 h 20 min')).toBeInTheDocument();
    expect(within(jam).getByText('Vegan · Gluten free')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Sour cherry jam' })).toHaveAttribute(
      'href',
      '/s/the-sunday-kitchen/c2',
    );
    expect(rowTitles()).toHaveLength(5);
  });

  it('filters to vegetarian recipes, then to those under 30 minutes', async () => {
    renderContents();
    fireEvent.click(await screen.findByRole('button', { name: 'Vegetarian' }));
    expect(rowTitles()).toEqual(['Sour cherry jam', 'Polenta with cheese']);
    fireEvent.click(screen.getByRole('button', { name: 'Under 30 min' }));
    expect(rowTitles()).toEqual(['Polenta with cheese']);
  });

  it('folds a long book after ten rows and opens the rest', async () => {
    const long = Array.from({ length: 14 }, (_, index) =>
      cookbookChapter(index + 1, `Recipe ${index + 1}`, 'recipe', {
        totalMinutes: 20,
        diet: [],
        difficulty: null,
      }),
    );
    renderContents(long);
    await screen.findByRole('heading', { name: 'Recipes' });
    expect(rowTitles()).toHaveLength(10);
    fireEvent.click(screen.getByRole('button', { name: 'Show 4 more' }));
    expect(rowTitles()).toHaveLength(14);
  });

  it('shows a guide book as Steps with the difficulty and no diet filter', async () => {
    const guide = cookbookChapter(1, 'A stool', 'how_to', {
      totalMinutes: 120,
      diet: [],
      difficulty: 'some_practice',
    });
    renderContents([guide], 'steps');
    expect(await screen.findByRole('heading', { name: 'Steps' })).toBeInTheDocument();
    expect(screen.getByRole('columnheader', { name: 'Difficulty' })).toBeInTheDocument();
    expect(screen.getByText('Some practice')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Vegetarian' })).toBeNull();
  });

  it('leaves a guide in a recipe book out of the count of recipes', async () => {
    const guide = cookbookChapter(6, 'Season a pan', 'how_to', {
      totalMinutes: 40,
      diet: [],
      difficulty: 'easy',
    });
    renderContents([...sundayKitchen, guide]);
    expect(await screen.findByText('4 recipes')).toBeInTheDocument();
    expect(rowTitles()).toContain('Season a pan');
  });

  it('says so when no recipe passes the filters', async () => {
    renderContents(sundayKitchen.filter((chapter) => chapter.number !== 3));
    fireEvent.click(await screen.findByRole('button', { name: 'Under 30 min' }));
    expect(screen.getByText('No recipe matches these filters.')).toBeInTheDocument();
  });
});
