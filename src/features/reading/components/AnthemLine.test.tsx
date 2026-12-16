/**
 * Tests for the line under an official national anthem's author on its story page (story
 * ANTHEM-FLAGS-1; Robert's thread, 16 Dec 2026, board B24).
 */
import { screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { ClassicAuthor, StoryPageData } from '../api/storyPage';
import { AnthemLine } from './AnthemLine';

/**
 * A story page that holds only what AnthemLine reads: the classic's author record.
 *
 * @param author - the parts of the author record the test changes
 * @returns the story page's data
 */
function anthemStory(author: Partial<ClassicAuthor>): StoryPageData {
  const classicAuthor: ClassicAuthor = {
    name: 'Andrei Mureșanu',
    diedYear: 1863,
    sourceTitle: null,
    sourceUrl: null,
    translatorName: null,
    firstPublishedYear: 1848,
    anthemKind: 'national_official',
    anthemFlag: 'RO',
    ...author,
  };
  return {
    writer: { displayName: classicAuthor.name, handle: 'classics', bio: '', classicAuthor },
  } as StoryPageData;
}

describe('AnthemLine', () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it('names the country beside its flag, with the flag’s source and licence', async () => {
    const credits = {
      RO: {
        file: 'Flag of Romania.svg',
        source: 'https://commons.wikimedia.org/wiki/File:Flag_of_Romania.svg',
        licence: 'Public domain',
        licenceUrl: null,
      },
    };
    vi.stubGlobal(
      'fetch',
      vi.fn(() => Promise.resolve(new Response(JSON.stringify(credits), { status: 200 }))),
    );
    const { container } = renderWithProviders(<AnthemLine story={anthemStory({})} />, 'en');
    expect(screen.getByText('Official national anthem of Romania')).toBeInTheDocument();
    // The flag is our own copy and decoration: the words name the country.
    const flag = container.querySelector('img');
    expect(flag).toHaveAttribute('src', '/flags/ro.svg');
    expect(flag).toHaveAttribute('alt', '');
    const source = await screen.findByRole('link', { name: 'Wikimedia Commons' });
    expect(source).toHaveAttribute('href', credits.RO.source);
    expect(screen.getByText(/Public domain/)).toBeInTheDocument();
  });

  it('shows nothing for a regional anthem, which never has a flag', () => {
    const { container } = renderWithProviders(
      <AnthemLine story={anthemStory({ anthemKind: 'regional', anthemFlag: null })} />,
      'en',
    );
    expect(container).toBeEmptyDOMElement();
  });

  it('shows nothing for a country whose flag we don’t hold', () => {
    const { container } = renderWithProviders(
      <AnthemLine story={anthemStory({ anthemFlag: 'ZZ' })} />,
      'en',
    );
    expect(container).toBeEmptyDOMElement();
  });
});
