/**
 * Tests for the how-to reader (COOK-3b, board K02): the facts row, Materials and Tools with
 * ticks kept on this device, the Safety notes box before the steps, steps with ticks and check
 * lines, and the fallback to the chapter's own text.
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import HowToChapter from './HowToChapter';
import { materialAmountText, readHowToFields } from './howToReading';
import type { ChapterPictures } from './LayoutPictureView';

/** A small guide like board K02's sample. */
const stool = {
  difficulty: 'some_practice',
  total_minutes: 120,
  makes: '4 legs, 45 cm',
  risky_work: true,
  materials: [
    { quantity: 2, item: 'pine battens', note: '45 × 45 mm' },
    { quantity: 1, unit: 'sheet', item: 'sandpaper, grit 120' },
  ],
  tools: ['tape measure', 'try square'],
  safety_notes: 'Clamp the batten before sawing.\nWear eye protection.',
  steps: [
    { text: 'Mark 45 cm from one end.', check: 'the line goes all round' },
    { text: 'Saw on the waste side.' },
  ],
  story_behind: 'My first stool, built with my neighbour.',
};

/**
 * Draws the how-to reader in English.
 *
 * @param layoutFields - the stored fields (the stool unless a test gives others)
 * @param pictures - the chapter's pictures by ID
 */
function renderGuide(layoutFields: unknown = stool, pictures: ChapterPictures = {}) {
  render(
    <AppProviders i18n={createI18n('en')}>
      <HowToChapter
        chapterId="chapter-2"
        layoutFields={layoutFields}
        pictures={pictures}
        writerName="@tudor.makes"
        fallback={<p>The chapter text</p>}
      />
    </AppProviders>,
  );
}

afterEach(() => {
  window.localStorage.clear();
});

describe('HowToChapter', () => {
  it('shows the photo of the finished piece and a step photo under its step (S1-E3-14)', async () => {
    const pieceId = '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b01';
    const stepId = '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b02';
    renderGuide(
      {
        ...stool,
        picture: { id: pieceId, alt: 'The finished stool' },
        steps: [{ text: 'Saw.', picture: { id: stepId, alt: 'The saw' } }],
      },
      {
        [pieceId]: { state: 'visible', url: 'https://pictures.test/stool.webp' },
        [stepId]: { state: 'visible', url: 'https://pictures.test/saw.webp' },
      },
    );
    expect(await screen.findByRole('img', { name: 'The finished stool' })).toBeInTheDocument();
    expect(screen.getByRole('img', { name: 'The saw' }).closest('li')).toHaveTextContent('Saw.');
  });

  it('shows the facts, both lists, the safety notes, the steps and the story', async () => {
    renderGuide();
    expect(await screen.findByRole('group', { name: 'How-to' })).toBeInTheDocument();
    expect(screen.getByText('Some practice')).toBeInTheDocument();
    expect(screen.getByText('2 h')).toBeInTheDocument();
    expect(screen.getByText('4 legs, 45 cm')).toBeInTheDocument();
    expect(
      screen.getByRole('button', { name: 'Got it: 1 sheet sandpaper, grit 120' }),
    ).toBeVisible();
    expect(screen.getByRole('button', { name: 'Got it: try square' })).toBeVisible();
    expect(screen.getByText('Wear eye protection.')).toBeInTheDocument();
    expect(screen.getByText('Check: the line goes all round')).toBeInTheDocument();
    expect(screen.getByText('My first stool, built with my neighbour.')).toBeInTheDocument();
  });

  it('puts the safety notes before the steps', async () => {
    renderGuide();
    const safety = await screen.findByRole('heading', { name: 'Safety notes' });
    const steps = screen.getByRole('heading', { name: 'Steps' });
    expect(safety.compareDocumentPosition(steps) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('keeps ticks on this device, one list each, and clears them all', async () => {
    renderGuide();
    await screen.findByRole('group', { name: 'How-to' });
    const step = screen.getByRole('button', { name: 'Done: step 1' });
    const tool = screen.getByRole('button', { name: 'Got it: tape measure' });
    fireEvent.click(step);
    fireEvent.click(tool);
    expect(step).toHaveAttribute('aria-pressed', 'true');
    expect(window.localStorage.getItem('recipe-ticks:chapter-2:steps')).toBe('[0]');
    expect(window.localStorage.getItem('recipe-ticks:chapter-2:tools')).toBe('[0]');
    fireEvent.click(screen.getByRole('button', { name: 'Clear check marks' }));
    expect(step).toHaveAttribute('aria-pressed', 'false');
    expect(window.localStorage.getItem('recipe-ticks:chapter-2:steps')).toBeNull();
  });

  it('shows the chapter text when the fields hold nothing to make from', async () => {
    renderGuide({ tools: ['saw'] });
    expect(await screen.findByText('The chapter text')).toBeInTheDocument();
    expect(screen.queryByRole('group', { name: 'How-to' })).not.toBeInTheDocument();
  });
});

describe('howToReading', () => {
  it('refuses fields it cannot read', () => {
    expect(readHowToFields({ difficulty: 'impossible', steps: [{ text: 'x' }] })).toBeNull();
    expect(readHowToFields(null)).toBeNull();
  });

  it('writes an amount in the reader’s language with the unit as typed', () => {
    expect(materialAmountText({ quantity: 0.5, unit: 'm' }, 'ro')).toBe('0,5 m');
    expect(materialAmountText({ item: 'glue' }, 'en')).toBe('');
  });
});
