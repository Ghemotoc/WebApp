/**
 * "Who can read this story?" in Story settings, as board D07 draws it (BOOKS D07, user story
 * 5.7): Visibility as three radio rows with their lines, and App only as a switch.
 */
import { fireEvent, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { StoryAnswers } from '../hooks/storyAnswers';

import { StoryWhoCanReadSection } from './StoryWhoCanReadSection';

/** The card for a public story on the web, with the answer setter spied on. */
function renderCard(changes: Partial<Pick<StoryAnswers, 'visibility' | 'isAppOnly'>> = {}) {
  const set = vi.fn();
  const answers = { visibility: 'public', isAppOnly: false, ...changes } as StoryAnswers;
  renderWithProviders(<StoryWhoCanReadSection answers={answers} set={set} />, 'en');
  return set;
}

describe('StoryWhoCanReadSection (board D07)', () => {
  it('shows Who can read it as a drop-down described by the chosen line', () => {
    renderCard();
    const choice = screen.getByRole('combobox', { name: 'Who can read it' });
    expect(choice).toHaveValue('public');
    expect(choice).toHaveAccessibleDescription(
      'Public: anyone can find it in Read, search, tags and on your profile.',
    );
    expect(screen.getAllByRole('option').map((option) => option.textContent)).toEqual([
      'Public',
      'Unlisted',
      'Private',
    ]);
  });

  it('picking Unlisted saves that answer', () => {
    const set = renderCard();
    fireEvent.change(screen.getByRole('combobox', { name: 'Who can read it' }), {
      target: { value: 'unlisted' },
    });
    expect(set).toHaveBeenCalledWith('visibility', 'unlisted');
  });

  it('App only is a switch that starts off and says nothing changes before the apps', () => {
    const set = renderCard();
    const appOnly = screen.getByRole('switch', { name: 'App only' });
    expect(appOnly).toHaveAttribute('aria-checked', 'false');
    expect(appOnly).toHaveAccessibleDescription(/aren’t out yet/);
    fireEvent.click(appOnly);
    expect(set).toHaveBeenCalledWith('isAppOnly', true);
  });
});
