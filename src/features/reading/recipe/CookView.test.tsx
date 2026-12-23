/**
 * Tests for the cook view (COOK-4a, board K03): it opens from Open cook view, shows one step at a
 * time with "Step N of M", moves with Previous, Next step and the arrow keys, keeps a started
 * timer running on other steps, leaves with Exit cook view or Escape, and remembers its step on
 * this device for 12 hours so a reload opens it again on the same step.
 */
import { act, fireEvent, render, screen, within } from '@testing-library/react';
import { afterEach, beforeAll, describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import { COOK_VIEW_MEMORY_MS, readCookViewMemory, saveCookViewMemory } from './cookViewMemory';
import RecipeChapter from './RecipeChapter';

/** The second step's photo. */
const photoId = '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b01';

/** Three steps, the first and last with a timer and the second with a photo. */
const dumplings = {
  serves: { amount: 4 },
  prep_minutes: 30,
  ingredients: [{ quantity: 12, item: 'plums' }],
  steps: [
    { text: 'Knead the dough.', timer_minutes: 5 },
    { text: 'Wrap each plum.', picture: { id: photoId, alt: 'A wrapped plum' } },
    { text: 'Simmer the dumplings.', timer_minutes: 12 },
  ],
};

// jsdom has no modal dialogs: open and close by the attribute, as the browser would.
beforeAll(() => {
  HTMLDialogElement.prototype.showModal = function showModal(this: HTMLDialogElement) {
    this.setAttribute('open', '');
  };
  HTMLDialogElement.prototype.close = function close(this: HTMLDialogElement) {
    this.removeAttribute('open');
  };
  Element.prototype.scrollIntoView = vi.fn();
});

afterEach(() => {
  window.localStorage.clear();
  vi.useRealTimers();
});

/** Draws the recipe in English and waits for it. */
async function renderRecipe() {
  render(
    <AppProviders i18n={createI18n('en')}>
      <RecipeChapter
        chapterId="chapter-7"
        chapterTitle="Plum dumplings"
        book={{ title: 'The Sunday Kitchen', writerHandle: 'mara.cooks', chapterNumber: 7 }}
        layoutFields={dumplings}
        pictures={{ [photoId]: { state: 'visible', url: 'https://pictures.test/plum.webp' } }}
        writerName="@mara.cooks"
        fallback={<p>The chapter text</p>}
      />
    </AppProviders>,
  );
  await screen.findByRole('group', { name: 'Recipe' });
}

/** The open cook view. */
function cookView() {
  return screen.getByRole('dialog', { name: 'Plum dumplings' });
}

describe('CookView', () => {
  it('shows the photo of the step on screen and no other (S1-E3-14)', async () => {
    await renderRecipe();
    fireEvent.click(screen.getByRole('button', { name: 'Open cook view' }));
    expect(within(cookView()).queryByRole('img')).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Next step' }));
    expect(within(cookView()).getByRole('img', { name: 'A wrapped plum' })).toBeInTheDocument();
  });

  it('opens on step 1 and moves with Next step, Previous and the arrow keys', async () => {
    await renderRecipe();
    fireEvent.click(screen.getByRole('button', { name: 'Open cook view' }));
    expect(cookView()).toHaveAttribute('open');
    expect(screen.getByText('Step 1 of 3')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Previous' })).toHaveAttribute(
      'aria-disabled',
      'true',
    );
    fireEvent.click(screen.getByRole('button', { name: 'Next step' }));
    expect(screen.getByText('Step 2 of 3')).toBeInTheDocument();
    fireEvent.keyDown(cookView(), { key: 'ArrowRight' });
    expect(screen.getByText('Step 3 of 3')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Next step' })).toHaveAttribute(
      'aria-disabled',
      'true',
    );
    fireEvent.keyDown(cookView(), { key: 'ArrowRight' });
    expect(screen.getByText('Step 3 of 3')).toBeInTheDocument();
    fireEvent.keyDown(cookView(), { key: 'ArrowLeft' });
    expect(screen.getByText('Step 2 of 3')).toBeInTheDocument();
  });

  it('keeps a timer running on the other steps and never moves on by itself', async () => {
    await renderRecipe();
    fireEvent.click(screen.getByRole('button', { name: 'Open cook view' }));
    vi.useFakeTimers();
    fireEvent.keyDown(cookView(), { key: ' ' });
    expect(screen.getByRole('button', { name: /^Pause, 5:00 left/ })).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Next step' }));
    expect(screen.getByRole('button', { name: /^Step 1: Pause/ })).toBeInTheDocument();
    await act(async () => {
      vi.advanceTimersByTime(301_000);
    });
    expect(screen.getByRole('button', { name: 'Step 1: 5 min done' })).toBeInTheDocument();
    expect(screen.getByText('Step 2 of 3')).toBeInTheDocument();
  });

  it('leaves with Exit cook view or Escape and remembers the step', async () => {
    await renderRecipe();
    fireEvent.click(screen.getByRole('button', { name: 'Open cook view' }));
    fireEvent.click(screen.getByRole('button', { name: 'Next step' }));
    fireEvent.click(screen.getByRole('button', { name: 'Exit cook view' }));
    expect(screen.getByRole('dialog', { hidden: true })).not.toHaveAttribute('open');
    expect(readCookViewMemory('chapter-7')).toMatchObject({ step: 1, isOpen: false });
    fireEvent.click(screen.getByRole('button', { name: 'Open cook view' }));
    expect(screen.getByText('Step 2 of 3')).toBeInTheDocument();
    fireEvent(cookView(), new Event('cancel', { cancelable: true }));
    expect(screen.getByRole('dialog', { hidden: true })).not.toHaveAttribute('open');
  });

  it('opens again on the same step after a reload', async () => {
    saveCookViewMemory('chapter-7', 2, true);
    await renderRecipe();
    expect(cookView()).toHaveAttribute('open');
    expect(screen.getByText('Step 3 of 3')).toBeInTheDocument();
  });
});

describe('cookViewMemory', () => {
  it('forgets the step after 12 hours', () => {
    saveCookViewMemory('chapter-7', 4, true);
    const savedAt = readCookViewMemory('chapter-7')?.savedAt ?? 0;
    expect(savedAt).toBeGreaterThan(0);
    expect(readCookViewMemory('chapter-7', savedAt + COOK_VIEW_MEMORY_MS)).not.toBeNull();
    expect(readCookViewMemory('chapter-7', savedAt + COOK_VIEW_MEMORY_MS + 1)).toBeNull();
  });

  it('ignores a broken memory', () => {
    window.localStorage.setItem('cook-view:chapter-7', '{"step":-1}');
    expect(readCookViewMemory('chapter-7')).toBeNull();
  });
});
