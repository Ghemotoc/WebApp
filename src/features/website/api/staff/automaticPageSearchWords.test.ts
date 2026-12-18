/**
 * Tests for reading a page's automatic search words for the staff fields (bundle SEO-META-1b).
 */
import { describe, expect, it, vi } from 'vitest';

import { wordsToStore } from '../../lib/pageSearchCatalogue';

import {
  automaticWordsAddress,
  automaticWordsFromHtml,
  fetchAutomaticPageSearchWords,
} from './automaticPageSearchWords';

const romanianPage =
  '<!doctype html><html lang="ro"><head><title>Citește povești · SiteName</title>' +
  '<meta name="description" content="Povești noi pe SiteName în fiecare zi."></head></html>';

describe('automaticWordsAddress', () => {
  it('reads English at the plain address and other languages under their prefix (LANG-1, LANG-2)', () => {
    expect(automaticWordsAddress('/help', 'en')).toBe('/help');
    expect(automaticWordsAddress('/help/getting-started', 'ro')).toBe('/ro/help/getting-started');
    expect(automaticWordsAddress('/discover', 'en')).toBe('/discover');
    expect(automaticWordsAddress('/discover/g/fantasy', 'ro')).toBe('/ro/discover/g/fantasy');
  });

  it('leaves a page with one address alone in every language', () => {
    expect(automaticWordsAddress('/sign-up', 'ro')).toBe('/sign-up');
  });
});

describe('automaticWordsFromHtml', () => {
  it('reads the title and description, with the site name as the placeholder', () => {
    expect(automaticWordsFromHtml(romanianPage, 'ro', 'SiteName')).toEqual({
      title: 'Citește povești · {{productName}}',
      description: 'Povești noi pe {{productName}} în fiecare zi.',
    });
  });

  it('gives nothing for a language the page is not written in', () => {
    expect(automaticWordsFromHtml(romanianPage, 'en', 'SiteName')).toBeNull();
  });
});

describe('fetchAutomaticPageSearchWords', () => {
  it('leaves the fields empty when the page cannot be read', async () => {
    const failing = vi.fn().mockRejectedValue(new Error('offline'));
    const warn = vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    await expect(
      fetchAutomaticPageSearchWords('/discover', 'ro', 'SiteName', failing),
    ).resolves.toBeNull();
    warn.mockRestore();
  });

  it('reads the page the server writes', async () => {
    const answering = vi.fn().mockResolvedValue(new Response(romanianPage, { status: 200 }));
    const words = await fetchAutomaticPageSearchWords('/discover', 'ro', 'SiteName', answering);
    expect(words?.title).toBe('Citește povești · {{productName}}');
    expect(answering).toHaveBeenCalledWith('/ro/discover', { headers: { Accept: 'text/html' } });
  });
});

describe('wordsToStore', () => {
  it('sends an untouched automatic text empty, so the page keeps following it', () => {
    expect(wordsToStore('Automatic', { saved: '', automatic: 'Automatic' })).toBe('');
  });

  it('stores a changed text, and keeps saved words as typed', () => {
    expect(wordsToStore('Mine', { saved: '', automatic: 'Automatic' })).toBe('Mine');
    expect(wordsToStore('Automatic', { saved: 'Saved', automatic: 'Automatic' })).toBe('Automatic');
  });
});
