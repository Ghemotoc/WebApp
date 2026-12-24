/**
 * Tests for the language of a visit that opened on a link naming one (S1-E18-25).
 * Who runs it: `npm test`.
 */
import i18next, { type i18n as I18nInstance } from 'i18next';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { saveDeviceLanguage } from '@/lib/language-preference';
import { currentVisitLanguage, endVisitLanguage, startVisitLanguage } from '@/lib/visit-language';

import { fetchOpenInterfaceLanguages } from '../hooks/useOpenInterfaceLanguages';
import { settleVisitLanguage } from './settleVisitLanguage';

vi.mock('../hooks/useOpenInterfaceLanguages', () => ({
  alwaysOpenLanguages: ['en', 'ro'],
  fetchOpenInterfaceLanguages: vi.fn(),
}));

/** An app that started in Swedish. */
async function swedishApp(): Promise<I18nInstance> {
  const instance = i18next.createInstance();
  await instance.init({ lng: 'sv', resources: { sv: {}, en: {}, ro: {} } });
  return instance;
}

beforeEach(() => {
  window.localStorage.clear();
  saveDeviceLanguage('en');
  startVisitLanguage('/sv/help', 'sv');
});
afterEach(() => {
  endVisitLanguage();
  vi.restoreAllMocks();
});

describe('the language of a visit that opened on a link naming one', () => {
  it('stays when the language is open', async () => {
    vi.mocked(fetchOpenInterfaceLanguages).mockResolvedValue(['en', 'ro', 'sv']);
    const app = await swedishApp();
    expect(await settleVisitLanguage(app)).toBe('sv');
    expect(app.language).toBe('sv');
  });

  it('gives way to the saved language when it is closed', async () => {
    vi.mocked(fetchOpenInterfaceLanguages).mockResolvedValue(['en', 'ro']);
    const app = await swedishApp();
    // Both callers ask at once, as the two hooks do.
    const answers = await Promise.all([settleVisitLanguage(app), settleVisitLanguage(app)]);
    expect(answers).toEqual([null, null]);
    expect(app.language).toBe('en');
  });

  it('stays when the open languages cannot be read', async () => {
    vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    vi.mocked(fetchOpenInterfaceLanguages).mockRejectedValue(new Error('no connection'));
    expect(await settleVisitLanguage(await swedishApp())).toBe('sv');
  });

  it('never undoes a language picked from the menu meanwhile', async () => {
    vi.mocked(fetchOpenInterfaceLanguages).mockResolvedValue(['en', 'ro']);
    const app = await swedishApp();
    const settled = settleVisitLanguage(app);
    endVisitLanguage();
    await app.changeLanguage('ro');
    expect(await settled).toBeNull();
    expect(app.language).toBe('ro');
  });

  it('is none at a plain address', () => {
    startVisitLanguage('/help', 'en');
    expect(currentVisitLanguage()).toBeNull();
  });
});
