/**
 * Tests for the recipe reader (COOK-2b, board K01): the facts row, the servings scaler and its
 * Reset, ingredient ticks kept on this device, step timers, the food safety line and the
 * fallback to the chapter's own text.
 */
import { act, fireEvent, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import type { ChapterPictures } from './LayoutPictureView';
import RecipeChapter from './RecipeChapter';

/** A small recipe like board K01's sample. */
const soup = {
  serves: { amount: 4 },
  prep_minutes: 15,
  cook_minutes: 80,
  ingredients: [
    { heading: 'For the soup' },
    { quantity: 750, unit: 'g', item: 'beef', note: 'in cubes' },
    { unit: 'to_taste', item: 'salt' },
  ],
  steps: [{ text: 'Brown the beef.' }, { text: 'Simmer.', timer_minutes: 2 }],
  tips: ['Better the next day.'],
  story_behind: 'My grandmother made it every Sunday.',
  allergens: ['celery'],
  diet: [],
};

/**
 * Draws the recipe reader in English.
 *
 * @param layoutFields - the stored fields (the soup unless a test gives others)
 * @param pictures - the chapter's pictures by ID
 */
function renderRecipe(layoutFields: unknown = soup, pictures: ChapterPictures = {}) {
  render(
    <AppProviders i18n={createI18n('en')}>
      <RecipeChapter
        chapterId="chapter-1"
        chapterTitle="Beef soup"
        book={{ title: 'The Sunday Kitchen', writerHandle: 'mara.cooks', chapterNumber: 7 }}
        layoutFields={layoutFields}
        pictures={pictures}
        writerName="@lia.writes"
        fallback={<p>The chapter text</p>}
      />
    </AppProviders>,
  );
}

afterEach(() => {
  window.localStorage.clear();
  vi.useRealTimers();
});

describe('RecipeChapter', () => {
  it('shows the facts, the ingredients, the steps and the notes', async () => {
    renderRecipe();
    expect(await screen.findByRole('group', { name: 'Recipe' })).toBeInTheDocument();
    expect(screen.getByText('1 h 35 min')).toBeInTheDocument();
    expect(screen.getByRole('heading', { name: 'For the soup' })).toBeInTheDocument();
    expect(screen.getByText('Brown the beef.')).toBeInTheDocument();
    expect(screen.getByText('Better the next day.')).toBeInTheDocument();
    expect(screen.getByText('My grandmother made it every Sunday.')).toBeInTheDocument();
    expect(screen.getByText('Cooking for others?')).toBeInTheDocument();
  });

  it('puts a dot between two diets but never before the first', async () => {
    renderRecipe({ ...soup, allergens: [], diet: ['vegan', 'gluten_free'] });
    const line = (await screen.findByText('Vegan')).closest('p');
    expect(line).toHaveTextContent(/^Vegan\s*· Gluten free$/);
  });

  it('scales the amounts with the servings and resets to the recipe', async () => {
    renderRecipe();
    await screen.findByRole('group', { name: 'Recipe' });
    expect(screen.getByRole('button', { name: /Got it: 750 g beef/ })).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'More servings' }));
    fireEvent.click(screen.getByRole('button', { name: 'More servings' }));
    fireEvent.click(screen.getByRole('button', { name: 'More servings' }));
    fireEvent.click(screen.getByRole('button', { name: 'More servings' }));
    expect(screen.getByRole('button', { name: /Got it: 1.5 kg beef/ })).toBeInTheDocument();
    expect(screen.getByText('Recipe serves 4')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Reset' }));
    expect(screen.getByRole('button', { name: /Got it: 750 g beef/ })).toBeInTheDocument();
    expect(screen.queryByText('Recipe serves 4')).not.toBeInTheDocument();
  });

  it('keeps a tick on this device and clears it', async () => {
    renderRecipe();
    await screen.findByRole('group', { name: 'Recipe' });
    const beef = screen.getByRole('button', { name: /Got it: 750 g beef/ });
    fireEvent.click(beef);
    expect(beef).toHaveAttribute('aria-pressed', 'true');
    expect(window.localStorage.getItem('recipe-ticks:chapter-1')).not.toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Clear check marks' }));
    expect(beef).toHaveAttribute('aria-pressed', 'false');
    expect(window.localStorage.getItem('recipe-ticks:chapter-1')).toBeNull();
  });

  it('runs a step timer to the end without moving on by itself', async () => {
    renderRecipe();
    await screen.findByRole('group', { name: 'Recipe' });
    vi.useFakeTimers();
    fireEvent.click(screen.getByRole('button', { name: 'Start 2 min' }));
    expect(screen.getByRole('button', { name: /Pause, 2:00 left/ })).toBeInTheDocument();
    await act(async () => {
      vi.advanceTimersByTime(121_000);
    });
    expect(screen.getByRole('button', { name: '2 min done' })).toBeInTheDocument();
    expect(screen.getByText('Step 2: 2 min done.')).toBeInTheDocument();
  });

  it('shows the chapter text when the fields hold nothing to cook from', async () => {
    renderRecipe({ tips: ['Only a tip.'] });
    expect(await screen.findByText('The chapter text')).toBeInTheDocument();
    expect(screen.queryByRole('group', { name: 'Recipe' })).not.toBeInTheDocument();
  });

  it('prints only the recipe sheet, at the chosen servings, while the page prints', async () => {
    renderRecipe();
    await screen.findByRole('group', { name: 'Recipe' });
    const print = vi.spyOn(window, 'print').mockImplementation(() => undefined);
    fireEvent.click(screen.getByRole('button', { name: 'Print' }));
    expect(print).toHaveBeenCalled();
    expect(document.querySelector('.recipe-print-sheet')).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'More servings' }));
    fireEvent.click(screen.getByRole('button', { name: 'More servings' }));
    fireEvent.click(screen.getByRole('button', { name: 'More servings' }));
    fireEvent.click(screen.getByRole('button', { name: 'More servings' }));
    act(() => {
      window.dispatchEvent(new Event('beforeprint'));
    });
    const sheet = document.querySelector('.recipe-print-sheet');
    expect(sheet).not.toBeNull();
    expect(sheet).toHaveTextContent('The Sunday Kitchen · Recipe 7');
    expect(sheet).toHaveTextContent('Beef soup');
    expect(sheet).toHaveTextContent('1.5 kg beef, in cubes');
    expect(sheet).toHaveTextContent('Simmer. (2 min)');
    expect(sheet).toHaveTextContent('“My grandmother made it every Sunday.”');
    expect(sheet).toHaveTextContent('Contains: celery');
    expect(sheet).toHaveTextContent('@mara.cooks');
    act(() => {
      window.dispatchEvent(new Event('afterprint'));
    });
    expect(document.querySelector('.recipe-print-sheet')).toBeNull();
  });

  it('shows the photo of the dish above the facts and a step photo under its step (S1-E3-14)', async () => {
    const dishId = '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b01';
    const stepId = '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b02';
    renderRecipe(
      {
        ...soup,
        picture: { id: dishId, alt: 'A bowl of soup' },
        steps: [{ text: 'Brown the beef.', picture: { id: stepId, alt: 'Brown beef' } }],
      },
      {
        [dishId]: { state: 'visible', url: 'https://pictures.test/dish.webp' },
        [stepId]: { state: 'visible', url: 'https://pictures.test/step.webp' },
      },
    );
    const dish = await screen.findByRole('img', { name: 'A bowl of soup' });
    // The dish comes before the facts row in reading order.
    expect(dish.compareDocumentPosition(screen.getByText('Prep'))).toBe(
      Node.DOCUMENT_POSITION_FOLLOWING,
    );
    const step = screen.getByRole('img', { name: 'Brown beef' }).closest('li');
    expect(step).toHaveTextContent('Brown the beef.');
    expect(screen.getAllByRole('button', { name: /Report/ })).toHaveLength(2);
  });

  it('a photo still in its check shows the quiet box, never the photo', async () => {
    const dishId = '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b01';
    renderRecipe(
      { ...soup, picture: { id: dishId, alt: 'A bowl of soup' } },
      { [dishId]: { state: 'checking', url: null } },
    );
    expect(await screen.findByText('Picture being checked')).toBeInTheDocument();
    expect(screen.queryByRole('img', { name: 'A bowl of soup' })).toBeNull();
  });
});
