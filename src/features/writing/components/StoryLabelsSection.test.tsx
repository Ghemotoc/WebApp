/**
 * Tests for StoryLabelsSection's line about the apps (S1-E5-58): only Adult has it, it belongs to
 * the rating's own words, and it is marked as English while it waits for its translation.
 */
import { screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { useMyAgeBand } from '@/features/account/hooks/useMyAgeBand';
import type { StoryRating } from '@/schemas/story';
import { renderWithProviders } from '@/test/renderWithProviders';

import { emptyAnswers } from '../hooks/useNewStoryForm';

import { StoryLabelsSection } from './StoryLabelsSection';

vi.mock('@/features/account/hooks/useMyAgeBand', () => ({ useMyAgeBand: vi.fn() }));

const line = /Our apps don’t show Adult stories to readers/;

/** Draws the section for an adult writer with this rating picked. */
function draw(rating: StoryRating | null, language: 'en' | 'ro' = 'en') {
  const answers = { ...emptyAnswers('en'), rating };
  renderWithProviders(<StoryLabelsSection answers={answers} errors={{}} set={vi.fn()} />, language);
}

describe('StoryLabelsSection', () => {
  beforeEach(() => vi.mocked(useMyAgeBand).mockReturnValue('18_plus'));

  it("a writer who picks Adult reads that the apps don't show the story to readers", () => {
    draw('18_plus');
    expect(screen.getByText(line).closest('p')).toHaveAttribute('id', 'story-rating-hint');
  });

  it.each(['all_ages', '13_plus', '16_plus', null] as const)(
    'with the rating %s the line is not there',
    (rating) => {
      draw(rating);
      expect(screen.queryByText(line)).toBeNull();
    },
  );

  it('a Romanian page reads it in English, marked as English, until the translation is in', () => {
    draw('18_plus', 'ro');
    expect(screen.getByText(line)).toHaveAttribute('lang', 'en');
  });
});
