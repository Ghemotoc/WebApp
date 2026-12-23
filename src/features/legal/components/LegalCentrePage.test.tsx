/**
 * Tests for the Legal centre page and the "We've updated our Terms" notice (story S1-E14-01).
 * The data hooks are replaced with fixed answers, so these tests check what the screens do with
 * them; the database side is tested in supabase/tests/database/015 to 017.
 */
import { fireEvent, screen } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { brand } from '@/config/brand';
import { fitSearchTitle } from '@/lib/searchTitle';
import { searchTitleExtras } from '@/lib/searchTitleWords';
import { renderWithProviders } from '@/test/renderWithProviders';

import type { LegalVersion } from '../api/legalDocuments';
import { useLegalAcceptance } from '../hooks/useLegalAcceptance';
import { useLegalVersions } from '../hooks/useLegalVersions';

import { LegalCentrePage } from './LegalCentrePage';
import { LegalUpdateNotice } from './LegalUpdateNotice';

vi.mock('../hooks/useLegalVersions', () => ({ useLegalVersions: vi.fn() }));
vi.mock('../hooks/useLegalAcceptance', () => ({ useLegalAcceptance: vi.fn() }));

/** A stored terms text with one line that applies after the invited test and one placeholder. */
const termsBody = [
  '## In short',
  '',
  '- The agreement with {{productName}}.',
  '',
  '## 1. Who can join',
  '',
  '**In short** (as on the board)',
  '',
  '- {{afterTheInvitedTest}} You must be 13 or older.',
  '',
  '**Full text**',
  '',
  'The licence lasts [number] days.',
].join('\n');

/** One version row, in the given language. */
function version(language: string): LegalVersion {
  return {
    id: `terms-${language}`,
    version_label: '0.1',
    language,
    title: language === 'ro' ? 'Termeni de utilizare' : 'Terms of use',
    body_markdown: termsBody,
    change_summary: null,
    is_lawyer_reviewed: false,
    published_at: '2026-10-17T12:00:00Z',
  };
}

/** Pretends the versions have loaded. */
function loadedVersions(versions: LegalVersion[]) {
  vi.mocked(useLegalVersions).mockReturnValue({
    isPending: false,
    isError: false,
    data: versions,
    refetch: vi.fn(),
  } as unknown as ReturnType<typeof useLegalVersions>);
}

/** Opens the Legal centre at an address. */
function openLegalCentre(path: string, language: 'ro' | 'en' = 'en') {
  const router = createMemoryRouter(
    ['/legal/:documentSlug', '/ro/legal/:documentSlug'].map((address) => ({
      path: address,
      element: <LegalCentrePage />,
    })),
    { initialEntries: [path] },
  );
  return renderWithProviders(<RouterProvider router={router} />, language);
}

describe('LegalCentrePage', () => {
  beforeEach(() => vi.clearAllMocks());

  it('names only the open languages a document is written in (S1-E18-01)', () => {
    // A German text waits for German to open; a text in one language needs no line.
    loadedVersions([version('en'), version('de')]);
    openLegalCentre('/legal/terms');
    expect(screen.queryByText(/^In .*(English|German)/)).not.toBeInTheDocument();
  });

  it('shows the terms with their sections, the version line and the questions, and no draft label or version history', () => {
    loadedVersions([version('en'), version('ro')]);
    openLegalCentre('/legal/terms');
    expect(screen.getByRole('heading', { level: 1, name: 'Terms of use' })).toBeInTheDocument();
    expect(screen.getByRole('heading', { level: 2, name: '1. Who can join' })).toBeInTheDocument();
    expect(screen.getByText('In English and Romanian')).toBeInTheDocument();
    // Robert, 9 Dec 2026: nothing public says "draft", and the version history is gone.
    expect(screen.queryByText(/Draft/)).not.toBeInTheDocument();
    expect(screen.queryByRole('heading', { name: 'Version history' })).not.toBeInTheDocument();
    // Bundle 10 (board J08): every document has the side column's ways to ask or report.
    expect(screen.getByRole('link', { name: 'Write to us' })).toHaveAttribute('href', '/contact');
    expect(screen.getByRole('link', { name: 'the report form' })).toHaveAttribute(
      'href',
      '/report',
    );
  });

  it('shows no drafting notes: no after-the-test label, explanation or proposed-section tag (AUDIT-1)', () => {
    loadedVersions([version('en')]);
    openLegalCentre('/legal/terms');
    expect(screen.getByText(/You must be 13 or older\./)).toBeInTheDocument();
    expect(screen.queryByText('After the invited test')).not.toBeInTheDocument();
    expect(screen.queryByText(/start only after the invited test/)).not.toBeInTheDocument();
    expect(screen.queryByText('Proposed section')).not.toBeInTheDocument();
    expect(screen.queryByText(/draft for lawyer review/)).not.toBeInTheDocument();
    expect(screen.queryByText(/afterTheInvitedTest/)).not.toBeInTheDocument();
  });

  it('highlights a placeholder that is still to be decided', () => {
    loadedVersions([version('en')]);
    openLegalCentre('/legal/terms');
    expect(screen.getByText('[number]').tagName).toBe('MARK');
  });

  it('fills the product name from the brand config', () => {
    loadedVersions([version('en')]);
    openLegalCentre('/legal/terms');
    expect(screen.getByText(/The agreement with/).textContent).not.toContain('{{productName}}');
  });

  it('shows the Romanian text in Romanian, marks its language and calls it no draft', () => {
    loadedVersions([version('en'), version('ro')]);
    openLegalCentre('/legal/terms', 'ro');
    const title = screen.getByRole('heading', { level: 1, name: 'Termeni de utilizare' });
    expect(title).toHaveAttribute('lang', 'ro');
    expect(screen.queryByText(/ciornă/i)).not.toBeInTheDocument();
  });

  it('shows the English text, and says so, when there is no text in the reader’s language', () => {
    loadedVersions([version('en')]);
    openLegalCentre('/legal/terms', 'ro');
    expect(screen.getByRole('heading', { level: 1, name: 'Terms of use' })).toHaveAttribute(
      'lang',
      'en',
    );
    expect(screen.getByText(/apare în engleză/)).toBeInTheDocument();
  });

  it('has one main heading, the document’s own name, and the same name in the tab (S1-E14-19)', () => {
    loadedVersions([version('en')]);
    openLegalCentre('/legal/terms');
    const mainHeadings = screen.getAllByRole('heading', { level: 1 });
    expect(mainHeadings.map((heading) => heading.textContent)).toEqual(['Terms of use']);
    // The same rule the server writes the first HTML's title by (server/legal-head.ts).
    const { productName } = brand;
    const extras = searchTitleExtras('legal', 'en');
    expect(document.title).toBe(fitSearchTitle('Terms of use', extras, productName));
  });

  it('leaves the server’s title alone while the document loads (S1-E14-19)', () => {
    document.title = 'The server’s title';
    vi.mocked(useLegalVersions).mockReturnValue({
      isPending: true,
      isError: false,
    } as unknown as ReturnType<typeof useLegalVersions>);
    openLegalCentre('/legal/terms');
    expect(document.title).toBe('The server’s title');
  });

  it('marks the open document in the row of documents', () => {
    loadedVersions([version('en')]);
    openLegalCentre('/legal/terms');
    expect(screen.getByRole('link', { name: 'Terms' })).toHaveAttribute('aria-current', 'page');
    expect(screen.getByRole('link', { name: 'Privacy notice' })).not.toHaveAttribute(
      'aria-current',
    );
  });

  it('keeps the reader on Romanian addresses at a Romanian address (S1-E14-10)', () => {
    loadedVersions([version('en'), version('ro')]);
    openLegalCentre('/ro/legal/terms', 'ro');
    const terms = screen.getByRole('link', { name: 'Termeni' });
    expect(terms).toHaveAttribute('href', '/ro/legal/terms');
    expect(terms).toHaveAttribute('aria-current', 'page');
  });

  it('says plainly when the page could not load, and offers to try again', () => {
    const refetch = vi.fn();
    vi.mocked(useLegalVersions).mockReturnValue({
      isPending: false,
      isError: true,
      refetch,
    } as unknown as ReturnType<typeof useLegalVersions>);
    openLegalCentre('/legal/terms');
    expect(screen.getByRole('alert')).toHaveTextContent('Couldn’t load this page');
    fireEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(refetch).toHaveBeenCalled();
  });

  it('says there is no such document for an unknown address', () => {
    loadedVersions([]);
    openLegalCentre('/legal/nothing-here');
    expect(
      screen.getByRole('heading', { name: 'There’s no document at this address' }),
    ).toBeInTheDocument();
    expect(screen.getByRole('heading', { level: 1, name: 'Legal center' })).toBeInTheDocument();
  });
});

describe('LegalUpdateNotice', () => {
  beforeEach(() => vi.clearAllMocks());

  /** Opens the notice inside a router, because it links to the Legal centre. */
  function openNotice() {
    const router = createMemoryRouter([{ path: '/', element: <LegalUpdateNotice /> }]);
    return renderWithProviders(<RouterProvider router={router} />, 'en');
  }

  it('shows nothing when nothing waits (or nobody is signed in)', () => {
    vi.mocked(useLegalAcceptance).mockReturnValue({
      documentsToAccept: [],
      accept: vi.fn(),
      isAccepting: false,
      acceptFailed: false,
    });
    const { container } = openNotice();
    expect(container).toBeEmptyDOMElement();
  });

  it('asks a signed-in person to accept the new terms, links to them and records the acceptance', () => {
    const accept = vi.fn();
    vi.mocked(useLegalAcceptance).mockReturnValue({
      documentsToAccept: [
        { document_slug: 'terms', version_label: '0.2', change_summary: 'Clearer rules' },
      ],
      accept,
      isAccepting: false,
      acceptFailed: false,
    });
    openNotice();
    expect(screen.getByRole('heading', { name: 'We’ve updated the Terms' })).toBeInTheDocument();
    expect(screen.getByText('Version 0.2 of the Terms: Clearer rules')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Read what changed' })).toHaveAttribute(
      'href',
      '/legal/terms',
    );
    fireEvent.click(screen.getByRole('button', { name: 'Accept and continue' }));
    expect(accept).toHaveBeenCalledWith(['terms']);
  });

  it('says plainly when accepting did not work', () => {
    vi.mocked(useLegalAcceptance).mockReturnValue({
      documentsToAccept: [{ document_slug: 'terms', version_label: '0.2', change_summary: '' }],
      accept: vi.fn(),
      isAccepting: false,
      acceptFailed: true,
    });
    openNotice();
    expect(screen.getByRole('alert')).toHaveTextContent('That didn’t work');
  });
});
