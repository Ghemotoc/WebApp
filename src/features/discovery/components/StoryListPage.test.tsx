/**
 * Unit tests for what a list page asks the database (S1-E5-39): the same question as the server's
 * first HTML, the reader's languages first on the classics while nobody picked a sort, and the
 * picked sort alone afterwards. The database is a stand-in that notes what it was asked.
 */
import { fireEvent, screen, waitFor } from '@testing-library/react';
import { MemoryRouter, Route, Routes } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { listQuestionCases } from '@/test/listQuestions';
import { renderWithProviders } from '@/test/renderWithProviders';

import { StoryListPage } from './StoryListPage';

/** What browse_stories() was asked, and the reading languages the reader picked in Settings. */
const state = vi.hoisted(() => ({
  asked: [] as Record<string, unknown>[],
  picked: null as string[] | null,
}));

vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: null, isKnown: true }),
}));
vi.mock('@/features/language/hooks/useReadingLanguages', async () => {
  const { useTranslation } = await import('react-i18next');
  return {
    useReadingLanguageFilter: () => {
      const { i18n } = useTranslation();
      return { languages: state.picked ?? [i18n.language], isDefault: state.picked === null };
    },
  };
});
vi.mock('@/lib/supabase', async (importOriginal) => ({
  ...(await importOriginal<typeof import('@/lib/supabase')>()),
  getSupabaseClient: () => {
    const nothing = Promise.resolve({ data: [], error: null });
    // A table's read, whatever it is narrowed by, answers with no rows.
    const table: unknown = new Proxy(() => table, {
      get: (_, name) => (name === 'then' ? nothing.then.bind(nothing) : () => table),
    });
    return Promise.resolve({
      from: () => table,
      rpc: (name: string, inputs: Record<string, unknown>) => {
        if (name !== 'browse_stories') return nothing;
        state.asked.push(inputs);
        return Promise.resolve({ data: { total: 0, stories: [] }, error: null });
      },
    });
  },
}));

/** Opens a list page in one language. */
function openList(address: string, language: 'en' | 'ro' = 'en') {
  renderWithProviders(
    <MemoryRouter initialEntries={[address]}>
      <Routes>
        <Route path="/discover/all/:listKind" element={<StoryListPage />} />
        <Route path="/discover/c/:categorySlug" element={<StoryListPage />} />
      </Routes>
    </MemoryRouter>,
    language,
  );
}

/** The questions for whole pages; a genre page's own row asks for 21 stories. */
function pagesAsked() {
  return state.asked.filter((question) => question.page_size === 20);
}

beforeEach(() => {
  // jsdom has no dialogs: opening the "Filter and sort" panel only marks it open.
  HTMLDialogElement.prototype.showModal = function showModal(this: HTMLDialogElement) {
    this.open = true;
  };
  state.asked = [];
  state.picked = null;
  window.sessionStorage.clear();
});

describe('what a list page asks the database (S1-E5-39)', () => {
  it.each(listQuestionCases)(
    '$path$query in $language asks what the first HTML asked',
    async ({ path, query, language, question }) => {
      openList(`${path}${query}`, language);
      await waitFor(() => expect(pagesAsked()).toEqual([question]));
    },
  );

  it('a reader with languages in Settings gets those first, at the same place in the list', async () => {
    state.picked = ['sv', 'en'];
    openList('/discover/all/classics?page=205', 'ro');
    await waitFor(() =>
      expect(pagesAsked()).toEqual([
        { list_kind: 'classics', languages_first: 'sv,en', page_size: 20, page_offset: 4080 },
      ]),
    );
  });

  it('"Popular" picked is by popularity only', async () => {
    openList('/discover/all/classics?sort=popular', 'ro');
    await waitFor(() =>
      expect(pagesAsked()).toEqual([
        { list_kind: 'classics', sort_order: 'popular', page_size: 20, page_offset: 0 },
      ]),
    );
  });

  it('a sort picked on an earlier list counts as picked', async () => {
    window.sessionStorage.setItem('story-list-sort', 'title_az');
    openList('/discover/all/classics', 'ro');
    await waitFor(() => expect(pagesAsked()).toHaveLength(1));
    expect(pagesAsked()[0]).toMatchObject({ sort_order: 'title_az' });
    expect(pagesAsked()[0]).not.toHaveProperty('languages_first');
  });

  it('a filter is no sort: the languages stay first', async () => {
    openList('/discover/all/classics', 'ro');
    fireEvent.click(await screen.findByRole('button', { name: /Filtrează/ }));
    fireEvent.click(await screen.findByText('Încheiată'));
    await waitFor(() => expect(pagesAsked()).toHaveLength(2));
    expect(pagesAsked()[1]).toEqual({
      list_kind: 'classics',
      completion: 'completed',
      languages_first: 'ro',
      page_size: 20,
      page_offset: 0,
    });
  });
});
