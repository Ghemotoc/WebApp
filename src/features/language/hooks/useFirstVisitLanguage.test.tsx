/**
 * Tests for the first visit's language once the open languages are known (LANG-3, S1-E18-27).
 * Who runs it: `npm test`.
 */
import { renderHook, waitFor } from '@testing-library/react';
import i18next, { type i18n as I18nInstance } from 'i18next';
import type { ReactNode } from 'react';
import { I18nextProvider } from 'react-i18next';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { saveDeviceLanguage } from '@/lib/language-preference';

import { useFirstVisitLanguage } from './useFirstVisitLanguage';
import { fetchOpenInterfaceLanguages } from './useOpenInterfaceLanguages';

vi.mock('./useOpenInterfaceLanguages', () => ({
  alwaysOpenLanguages: ['en', 'ro'],
  fetchOpenInterfaceLanguages: vi.fn(),
}));

/** An app that started in one language, with the hook running in it. */
async function appStartedIn(language: string): Promise<I18nInstance> {
  const instance = i18next.createInstance();
  await instance.init({ lng: language, resources: { sv: {}, en: {}, ro: {} } });
  renderHook(() => useFirstVisitLanguage(), {
    wrapper: ({ children }: { children: ReactNode }) => (
      <I18nextProvider i18n={instance}>{children}</I18nextProvider>
    ),
  });
  await waitFor(() => expect(fetchOpenInterfaceLanguages).toHaveBeenCalled());
  return instance;
}

beforeEach(() => {
  window.localStorage.clear();
  vi.mocked(fetchOpenInterfaceLanguages).mockReset();
  vi.spyOn(navigator, 'languages', 'get').mockReturnValue(['sv-SE', 'ro']);
});
afterEach(() => vi.restoreAllMocks());

describe('the first visit once the open languages are known', () => {
  it('stays in the language of the browser when it is open', async () => {
    vi.mocked(fetchOpenInterfaceLanguages).mockResolvedValue(['en', 'ro', 'sv']);
    const app = await appStartedIn('sv');
    await Promise.resolve();
    expect(app.language).toBe('sv');
  });

  it('gives a closed language up for the next one the browser prefers', async () => {
    vi.mocked(fetchOpenInterfaceLanguages).mockResolvedValue(['en', 'ro']);
    const app = await appStartedIn('sv');
    await waitFor(() => expect(app.language).toBe('ro'));
  });

  it('stays as it is when the open languages cannot be read', async () => {
    vi.mocked(fetchOpenInterfaceLanguages).mockRejectedValue(new Error('no connection'));
    const app = await appStartedIn('sv');
    await new Promise((resolve) => setTimeout(resolve, 20));
    expect(app.language).toBe('sv');
  });

  it('asks nothing when a language is saved in this browser', async () => {
    saveDeviceLanguage('en');
    const instance = i18next.createInstance();
    await instance.init({ lng: 'en', resources: { en: {} } });
    renderHook(() => useFirstVisitLanguage(), {
      wrapper: ({ children }: { children: ReactNode }) => (
        <I18nextProvider i18n={instance}>{children}</I18nextProvider>
      ),
    });
    expect(fetchOpenInterfaceLanguages).not.toHaveBeenCalled();
    expect(instance.language).toBe('en');
  });
});
