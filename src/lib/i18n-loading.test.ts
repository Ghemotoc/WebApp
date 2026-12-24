/**
 * Tests for loading only the language someone reads in (the reader speed fix, 21 Nov 2026; Romanian
 * too since SPEED-3, S1-E4-13).
 * What it checks: createI18n's changeLanguage() puts the new language's text in before it switches,
 * and leaves alone the text that is there already.
 * Note: src/test/setup.ts registers both up front, so "downloading" here reads that registry.
 */
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';
import { firstTextNamespaces } from '@/lib/i18n-loading';
import { registerAdsTranslations } from '@/features/ads/registerAdsTranslations';
import englishAds from '@/locales/en/ads.json';
import englishReading from '@/locales/en/reading.json';
import romanianReading from '@/locales/ro/reading.json';

describe('loading a language when someone switches to it', () => {
  it('switching to English puts in an English namespace the instance was missing', async () => {
    // An instance that has lost its English reading text, as a page that started in Romanian would be.
    const i18n = createI18n('ro');
    i18n.removeResourceBundle('en', 'reading');
    expect(i18n.hasResourceBundle('en', 'reading')).toBe(false);

    await i18n.changeLanguage('en');

    expect(i18n.language).toBe('en');
    expect(i18n.getResourceBundle('en', 'reading')).toEqual(englishReading);
  });

  it('a reader feature brings no text of its own; it arrives with the switch', async () => {
    // A page that started in Romanian and drew the reader's ad slot.
    const i18n = createI18n('ro');
    i18n.removeResourceBundle('en', 'ads');
    registerAdsTranslations(i18n);
    expect(i18n.hasResourceBundle('en', 'ads')).toBe(false);

    await i18n.changeLanguage('en');

    expect(i18n.getResourceBundle('en', 'ads')).toEqual(englishAds);
  });

  it('English text already in the instance, such as an admin override, is kept', async () => {
    const i18n = createI18n('ro');
    i18n.addResource('en', 'common', 'speedFixProbe', 'Kept as it was');

    await i18n.changeLanguage('en');

    expect(i18n.t('speedFixProbe')).toBe('Kept as it was');
  });

  it('a language without a text of its own reads in English, never in Romanian (S1-E18-01)', async () => {
    // Someone who read in Romanian and picks German, which lacks the staff texts.
    const i18n = createI18n('ro');
    i18n.removeResourceBundle('en', 'reading');

    await i18n.changeLanguage('de');

    expect(i18n.language).toBe('de');
    expect(i18n.getResourceBundle('en', 'reading')).toEqual(englishReading);
    // A staff text, which is only ever in English and Romanian.
    expect(i18n.t('maintenance.staffSignIn')).toBe(
      i18n.getResource('en', 'common', 'maintenance.staffSignIn'),
    );
  });

  it('switching to Romanian puts in the Romanian text before the language changes', async () => {
    // An instance without Romanian, as a page that started in English is (SPEED-3).
    const i18n = createI18n('en');
    for (const namespace of firstTextNamespaces) i18n.removeResourceBundle('ro', namespace);
    let textAtTheSwitch: unknown;
    i18n.on('languageChanged', () => {
      textAtTheSwitch = i18n.getResourceBundle('ro', 'reading');
    });

    await i18n.changeLanguage('ro');

    expect(i18n.language).toBe('ro');
    expect(textAtTheSwitch).toEqual(romanianReading);
  });
});
