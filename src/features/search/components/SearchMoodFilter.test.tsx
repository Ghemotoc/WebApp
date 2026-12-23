/**
 * Unit tests for the Mood drop-down of the search's filters (story S1-E5-16): it names the moods in
 * the interface language, passes the pick on and takes it off again, keeps a mood from the address
 * as the choice, and goes away when the moods can't be read.
 */
import { fireEvent, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import type { ListRequest } from '@/features/discovery/api/storyLists';
import { plainList } from '@/features/discovery/lib/listAddresses';
import { useMoods } from '@/features/writing/hooks/useMoods';
import { renderWithProviders } from '@/test/renderWithProviders';

import { SearchMoodFilter } from './SearchMoodFilter';

// The moods come from the database; here a fixed pair stands in for its answer.
vi.mock('@/features/writing/hooks/useMoods', () => ({ useMoods: vi.fn() }));

const search = plainList('search', 'salt');
const twoMoods = [
  { slug: 'sad', names: { en: 'Sad', ro: 'Trist' } },
  { slug: 'funny', names: { en: 'Funny', ro: 'Amuzant' } },
];

/**
 * Draws the drop-down.
 *
 * @param request - the search with its filters
 * @param language - the interface language
 * @returns what it passed on
 */
function drawFilter(request: ListRequest, language: 'en' | 'ro' = 'en') {
  const onChange = vi.fn();
  renderWithProviders(<SearchMoodFilter request={request} onChange={onChange} />, language);
  return onChange;
}

describe('SearchMoodFilter', () => {
  beforeEach(() => {
    vi.mocked(useMoods).mockReturnValue({ moods: twoMoods, loadFailed: false });
  });

  it('passes the picked mood on', async () => {
    const onPick = drawFilter(search);
    fireEvent.change(await screen.findByRole('combobox', { name: 'Mood' }), {
      target: { value: 'sad' },
    });
    expect(onPick).toHaveBeenCalledWith({ ...search, moodSlug: 'sad' });
  });

  it('takes the mood off with "Any mood"', async () => {
    const onPick = drawFilter({ ...search, moodSlug: 'sad' });
    const mood = await screen.findByRole('combobox', { name: 'Mood' });
    expect(mood).toHaveValue('sad');
    fireEvent.change(mood, { target: { value: '' } });
    expect(onPick).toHaveBeenCalledWith({ ...search, moodSlug: null });
  });

  it('names the moods in Romanian on a Romanian page', async () => {
    drawFilter(search, 'ro');
    await screen.findByRole('combobox', { name: 'Stare' });
    expect(screen.getByRole('option', { name: 'Trist' })).toBeInTheDocument();
  });

  it('keeps a mood from the address as the choice while the moods load', async () => {
    vi.mocked(useMoods).mockReturnValue({ moods: [], loadFailed: false });
    drawFilter({ ...search, moodSlug: 'sad' });
    expect(await screen.findByRole('combobox', { name: 'Mood' })).toHaveValue('sad');
  });

  it('shows nothing when the moods could not be read', () => {
    vi.mocked(useMoods).mockReturnValue({ moods: [], loadFailed: true });
    drawFilter(search);
    expect(screen.queryByRole('combobox')).not.toBeInTheDocument();
  });
});
