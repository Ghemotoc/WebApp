/**
 * Tests for GenrePickerField (story S1-E3-01): a genre typed in full is added, and the field waits
 * for the list of genres (fixed 28 Nov 2026, found by the S1-E12 epic check), and the empty field
 * offers the most common genres while typing searches them all (Robert, 29 Nov 2026).
 */
import { fireEvent, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { Genre } from '../api/genres';
import { useStoryListGenres } from '@/features/discovery/hooks/useStoryListGenres';

import { useGenres } from '../hooks/useGenres';

import { GenrePickerField } from './GenrePickerField';

vi.mock('../hooks/useGenres', () => ({ useGenres: vi.fn() }));
vi.mock('@/features/discovery/hooks/useStoryListGenres', () => ({ useStoryListGenres: vi.fn() }));

/** The one genre the tests pick. */
const erotica: Genre = {
  slug: 'erotica',
  groupKey: 'fiction',
  names: { en: 'Erotica', ro: 'Erotică' },
  minimumRating: '18_plus',
};

/** Makes useGenres answer with this list, as if it had loaded. */
function genresLoaded(genres: Genre[]) {
  vi.mocked(useGenres).mockReturnValue({ genres, isLoaded: genres.length > 0, loadFailed: false });
}

describe('GenrePickerField', () => {
  beforeEach(() => {
    genresLoaded([erotica]);
    vi.mocked(useStoryListGenres).mockReturnValue([]);
  });

  it('typing a genre in full adds it', () => {
    const onChange = vi.fn();
    renderWithProviders(<GenrePickerField genreSlugs={[]} onChange={onChange} rating="18_plus" />);
    fireEvent.change(screen.getByRole('combobox'), { target: { value: 'Erotica' } });
    expect(onChange).toHaveBeenCalledWith(['erotica']);
  });

  it('Enter on a name that is no genre says so, until the name changes (S1-E3-22)', () => {
    const onChange = vi.fn();
    renderWithProviders(<GenrePickerField genreSlugs={[]} onChange={onChange} rating="all_ages" />);
    const field = screen.getByRole('combobox');
    fireEvent.change(field, { target: { value: 'Smugglers' } });
    fireEvent.keyDown(field, { key: 'Enter' });
    expect(screen.getByRole('alert')).toHaveTextContent('Nu există niciun gen cu numele acesta.');
    expect(onChange).not.toHaveBeenCalled();
    fireEvent.change(field, { target: { value: 'Smuggler' } });
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
  });

  it('the field waits while the list of genres is loading, so nothing typed is lost', () => {
    vi.mocked(useGenres).mockReturnValue({ genres: [], isLoaded: false, loadFailed: false });
    renderWithProviders(<GenrePickerField genreSlugs={[]} onChange={vi.fn()} rating="18_plus" />);
    expect(screen.getByRole('combobox')).toBeDisabled();
  });

  it('a list that failed to load leaves the field open', () => {
    vi.mocked(useGenres).mockReturnValue({ genres: [], isLoaded: false, loadFailed: true });
    renderWithProviders(<GenrePickerField genreSlugs={[]} onChange={vi.fn()} rating="18_plus" />);
    expect(screen.getByRole('combobox')).toBeEnabled();
  });

  it('the empty field offers the 14 most common genres; typing offers every genre', () => {
    // Twenty genres, the last one the most used.
    const many: Genre[] = Array.from({ length: 20 }, (_, index) => ({
      slug: `genre_${String(index)}`,
      groupKey: 'fiction',
      names: { en: `Genre ${String(index)}`, ro: `Gen ${String(index)}` },
      minimumRating: 'all_ages' as const,
    }));
    genresLoaded(many);
    vi.mocked(useStoryListGenres).mockReturnValue([
      {
        slug: 'genre_19',
        groupKey: 'fiction',
        names: { en: 'Genre 19', ro: 'Gen 19' },
        storyCount: 9,
      },
    ]);
    const { container } = renderWithProviders(
      <GenrePickerField genreSlugs={[]} onChange={vi.fn()} rating="all_ages" />,
    );
    const offered = () =>
      [...container.querySelectorAll('datalist option')].map((option) =>
        option.getAttribute('value'),
      );
    expect(offered()).toHaveLength(14);
    // The interface opens in Romanian, so the names are the Romanian ones.
    expect(offered()[0]).toBe('Gen 19');
    fireEvent.change(screen.getByRole('combobox'), { target: { value: 'Gen' } });
    expect(offered()).toHaveLength(20);
  });
});
