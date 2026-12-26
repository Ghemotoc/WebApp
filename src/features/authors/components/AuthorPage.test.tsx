/**
 * Tests for a classic writer's page (story S1-E5-17; board A20): the facts, the button, the life in
 * two languages, the grid with the kinds as filters, and a writer nobody has written about yet.
 * Who has a page at all is tested in supabase/tests/database/702-writer-pages.test.sql.
 */
import { fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter, Route, Routes } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import type { ListedStory } from '@/features/discovery/api/storyLists';
import { renderWithProviders } from '@/test/renderWithProviders';

import type { AuthorPageData } from '../api/authorPage';
import { useAuthorPage } from '../hooks/useAuthorPage';
import { useAuthorWorks } from '../hooks/useAuthorWorks';

import { AuthorPage } from './AuthorPage';

vi.mock('../hooks/useAuthorPage', () => ({
  useAuthorPage: vi.fn(),
  useAuthorPortrait: () => ({ data: null }),
}));
vi.mock('../hooks/useAuthorWorks', () => ({ useAuthorWorks: vi.fn() }));
vi.mock('@/features/ads/components/PageAdSlot', () => ({ PageAdSlot: () => null }));

/** One work as a list gives it. */
function work(slug: string, title: string, workKind: string): ListedStory {
  return {
    id: slug,
    slug,
    title,
    blurb: 'A childhood by a river.',
    writer: { handle: 'classics', displayName: 'Ana Testescu', rank: null },
    categorySlug: 'fiction',
    languageCode: 'ro',
    completionStatus: 'completed',
    rating: 'all_ages',
    coverKind: 'automatic',
    drawnCover: null,
    chapterCount: 1,
    lastChapterPublishedAt: null,
    reads: null,
    appOnly: false,
    languages: [],
    translatorName: null,
    workKind,
  };
}

/** A made-up writer with a life in two languages. */
const writer: AuthorPageData = {
  id: 'author-1',
  slug: 'ana-testescu',
  name: 'Ana Testescu',
  birthYear: 1839,
  diedYear: 1889,
  pronoun: 'she',
  texts: {
    en: { lede: 'Storyteller', bio: 'She wrote by a river.\n\nShe kept bees.', fun_fact: 'Bees.' },
    ro: { bio: 'A scris lângă un râu.' },
  },
  sources: [{ label: 'A library', url: 'https://example.test/ana' }],
  portrait: null,
  languages: ['ro', 'fr'],
  worksCount: 4,
  kinds: [
    { kind: 'novel', count: 1 },
    { kind: 'fairy_tale', count: 2 },
  ],
  best: work('amintiri', 'Amintiri', 'novel'),
};

/** Opens the page with what the database answers. */
function open(answer: AuthorPageData | null, language: 'en' | 'ro' = 'en') {
  vi.mocked(useAuthorPage).mockReturnValue({
    data: answer,
    isError: false,
  } as ReturnType<typeof useAuthorPage>);
  renderWithProviders(
    <MemoryRouter initialEntries={['/authors/ana-testescu']}>
      <Routes>
        <Route path="/authors/:authorSlug" element={<AuthorPage />} />
      </Routes>
    </MemoryRouter>,
    language,
  );
}

beforeEach(() => {
  vi.mocked(useAuthorWorks).mockReturnValue({
    total: 3,
    popularIn: null,
    stories: [work('ursul', 'Ursul', 'fairy_tale')],
    hasMore: true,
    loadMore: vi.fn(),
    isLoadingMore: false,
    isLoaded: true,
    loadFailed: false,
  });
});

describe('a classic writer’s page', () => {
  it('shows the facts and one main button to the work to start with', () => {
    open(writer);
    expect(screen.getByRole('heading', { level: 1, name: 'Ana Testescu' })).toBeVisible();
    expect(screen.getByText('Works').nextSibling).toHaveTextContent('4');
    expect(screen.getByText('Lived').nextSibling).toHaveTextContent('1839–1889');
    expect(screen.getByText('Wrote in').nextSibling).toHaveTextContent('Romanian and French');
    expect(screen.getByRole('link', { name: 'Start with Amintiri' })).toHaveAttribute(
      'href',
      '/s/amintiri',
    );
  });

  it('switches the life to another language and marks its words', () => {
    open(writer);
    const life = screen.getByRole('region', { name: 'Her life' });
    expect(within(life).getByText('She kept bees.')).toBeVisible();
    fireEvent.click(within(life).getByRole('button', { name: 'Română' }));
    const paragraph = within(life).getByText('A scris lângă un râu.');
    expect(paragraph.closest('[lang]')).toHaveAttribute('lang', 'ro');
    // The fun fact exists in English only, so it goes with the English life.
    expect(within(life).queryByText('Bees.')).toBeNull();
  });

  it('filters the grid by kind, and shows every work when the kind is pressed again', () => {
    open(writer);
    const kind = screen.getByRole('button', { name: 'Fairy tales · 2' });
    fireEvent.click(kind);
    expect(useAuthorWorks).toHaveBeenLastCalledWith(writer, 'fairy_tale');
    expect(kind).toHaveAttribute('aria-pressed', 'true');
    fireEvent.click(kind);
    expect(useAuthorWorks).toHaveBeenLastCalledWith(writer, null);
    expect(screen.getByRole('button', { name: 'Show 20 more' })).toBeVisible();
  });

  it('keeps the facts and the works of a writer without a biography, with no empty box', () => {
    open({ ...writer, texts: {}, sources: [], pronoun: null, birthYear: null, diedYear: null });
    expect(screen.queryByRole('heading', { name: /life/i })).toBeNull();
    expect(screen.queryByText('Fun fact')).toBeNull();
    expect(screen.queryByText('Lived')).toBeNull();
    expect(screen.getByRole('heading', { name: 'Other works' })).toBeVisible();
    expect(screen.getByRole('heading', { name: 'Start here' })).toBeVisible();
  });

  it('says the page isn’t here when the database finds none', async () => {
    open(null);
    expect(screen.queryByText('Ana Testescu')).toBeNull();
    expect(await screen.findByRole('heading', { level: 1 })).toBeVisible();
  });
});
