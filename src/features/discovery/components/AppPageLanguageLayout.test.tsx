/**
 * Tests for the address of an app page on a first visit (LANG-2, LANG-3; story S1-E18-02): the app
 * starts in English or Romanian and a browser's other language follows a moment later, and the
 * address has to follow it. Made-up Danish texts stand in for an open language.
 * Who runs it: `npm test`.
 */
import { act, render, screen } from '@testing-library/react';
import i18next, { type i18n as Translation } from 'i18next';
import { I18nextProvider } from 'react-i18next';
import { createMemoryRouter, RouterProvider, useLocation } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { LANGUAGE_STORAGE_KEY } from '@/lib/language-preference';

import { AppPageLanguageLayout } from './AppPageLanguageLayout';

vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: null, isKnown: true }),
}));
vi.mock('@/features/language/hooks/useOpenInterfaceLanguages', () => ({
  useOpenInterfaceLanguagesState: () => ({ languages: ['en', 'ro', 'da'], isKnown: true }),
}));

/** Shows the address, so a test can read it. */
function Address() {
  return <p data-testid="address">{useLocation().pathname}</p>;
}

/** Opens Discover at an address, in an app that started in English. */
async function openDiscover(address: string): Promise<Translation> {
  const translation = i18next.createInstance();
  await translation.init({
    lng: 'en',
    fallbackLng: 'en',
    resources: { en: { test: { a: 'a' } }, ro: { test: { a: 'a' } }, da: { test: { a: 'a' } } },
  });
  const page = { path: 'discover', element: <Address /> };
  const router = createMemoryRouter(
    [{ element: <AppPageLanguageLayout />, children: [page, { ...page, path: 'da/discover' }] }],
    { initialEntries: [{ pathname: address, key: 'default' }] },
  );
  render(
    <I18nextProvider i18n={translation}>
      <RouterProvider router={router} />
    </I18nextProvider>,
  );
  return translation;
}

beforeEach(() => {
  localStorage.clear();
});

describe('the address of an app page on a first visit', () => {
  it('follows the browser’s language when that arrives after the page', async () => {
    const translation = await openDiscover('/discover');
    expect(screen.getByTestId('address')).toHaveTextContent('/discover');
    await act(async () => {
      await translation.changeLanguage('da');
    });
    expect(screen.getByTestId('address')).toHaveTextContent('/da/discover');
  });

  it('gives the interface the language it names', async () => {
    const translation = await openDiscover('/da/discover');
    await vi.waitFor(() => expect(translation.language).toBe('da'));
    expect(screen.getByTestId('address')).toHaveTextContent('/da/discover');
  });

  it('stays when the visitor picks a language from the menu', async () => {
    const translation = await openDiscover('/discover');
    // The menu saves the choice before it switches.
    localStorage.setItem(LANGUAGE_STORAGE_KEY, 'da');
    await act(async () => {
      await translation.changeLanguage('da');
    });
    expect(screen.getByTestId('address').textContent).toBe('/discover');
  });
});
