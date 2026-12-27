/** Tests for making a classic's file, with the drawing and the worker stood in (S1-E5-31). */
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { makeBookFile } from '@/lib/book-file/makeBookFile';
import { createI18n } from '@/lib/i18n';
import type { AppSupabaseClient } from '@/lib/supabase';

import { fetchClassicDownload } from '../api/classicDownload';
import { classicStory, freeSourceFacts } from '../classicFixtures';
import { registerClassicDownloadTranslations } from '../registerClassicDownloadTranslations';

import type { Translate } from './bookFileWords';
import {
  downloadClassic,
  namesUnnamedSource,
  translationLicenceOf,
  type ClassicDownloadChoice,
} from './downloadClassic';

vi.mock('../api/classicDownload', () => ({ fetchClassicDownload: vi.fn() }));
vi.mock('./bookCover', () => ({ drawClassicCover: () => Promise.resolve(new Uint8Array([1])) }));
vi.mock('@/lib/book-file/makeBookFile', () => ({ makeBookFile: vi.fn() }));
vi.mock('@/features/reading/api/chapter', () => ({
  fetchChapter: (_client: unknown, _slug: string, code: string) =>
    Promise.resolve({
      kind: 'chapter',
      kindNumber: Number(code.slice(1)),
      title: `Title ${code}`,
      body: `Text of ${code}.`,
      layout: 'prose',
      isCentredPoem: false,
      playCast: null,
      isTeaser: false,
      appOnly: false,
      adultGate: null,
      matureGate: null,
      missingTranslation: null,
      publishedAt: '2026-12-01T09:00:00Z',
      editedAt: null,
    }),
}));

const i18n = createI18n('en');
registerClassicDownloadTranslations(i18n);
const t = i18n.getFixedT('en', 'classicDownload') as unknown as Translate;

/** Runs a download of the made-up classic. */
function run(choice: ClassicDownloadChoice) {
  return downloadClassic(classicStory(), freeSourceFacts, choice, {
    client: {} as AppSupabaseClient,
    t,
    languageCode: 'en',
    onChapter: vi.fn(),
    signal: new AbortController().signal,
  });
}

describe('downloadClassic', () => {
  beforeEach(() => {
    vi.mocked(fetchClassicDownload).mockResolvedValue(freeSourceFacts);
    vi.mocked(makeBookFile).mockReset();
    vi.mocked(makeBookFile).mockResolvedValue({ result: 'made', file: new Uint8Array([1, 2]) });
  });

  it('puts every chapter in the whole book and names the file after it', async () => {
    const answer = await run({ chapterCode: null, format: 'epub' });
    expect(answer).toMatchObject({ result: 'made', fileName: 'The Storm.epub' });
    const planned = JSON.stringify(vi.mocked(makeBookFile).mock.calls[0]?.[0].plan);
    for (const code of ['c1', 'c2', 'c3']) expect(planned).toContain(`Text of ${code}.`);
    expect(planned).toContain('First published in 1851.');
    expect(planned).not.toMatch(/ISBN|All rights reserved|©/);
  });

  it('holds one chapter only when one was picked', async () => {
    const answer = await run({ chapterCode: 'c2', format: 'pdf' });
    expect(answer).toMatchObject({ result: 'made', fileName: 'The Storm, Chapter 2.pdf' });
    const planned = JSON.stringify(vi.mocked(makeBookFile).mock.calls[0]?.[0].plan);
    expect(planned).toContain('Text of c2.');
    expect(planned).not.toContain('Text of c1.');
  });

  it('makes no file when the text changed or the answer became no', async () => {
    vi.mocked(fetchClassicDownload).mockResolvedValue({ ...freeSourceFacts, version: 'v2' });
    await expect(run({ chapterCode: null, format: 'epub' })).resolves.toEqual({
      result: 'unavailable',
    });
    vi.mocked(fetchClassicDownload).mockResolvedValue(null);
    await expect(run({ chapterCode: null, format: 'epub' })).resolves.toEqual({
      result: 'unavailable',
    });
    expect(makeBookFile).not.toHaveBeenCalled();
  });

  it('passes on why there is no PDF', async () => {
    vi.mocked(makeBookFile).mockResolvedValue({ result: 'noPdf', reason: 'letters' });
    await expect(run({ chapterCode: null, format: 'pdf' })).resolves.toEqual({
      result: 'noPdf',
      reason: 'letters',
    });
  });
});

describe('translationLicenceOf', () => {
  /** The kind of words the license at this address gets. */
  function kindOf(address: string) {
    const url = `https://creativecommons.org/${address}`;
    const answer = {
      ...freeSourceFacts,
      translation_licence_name: 'X',
      translation_licence_url: url,
    };
    return translationLicenceOf(answer)?.kind;
  }

  it('picks the words for each open license', () => {
    expect(kindOf('licenses/by/3.0/ro/')).toBe('by');
    expect(kindOf('licenses/by-sa/4.0/')).toBe('by-sa');
    expect(kindOf('publicdomain/zero/1.0/')).toBe('zero');
  });

  it('gives any other book none, also before the database names a license', () => {
    expect(translationLicenceOf(freeSourceFacts)).toBeNull();
  });
});

describe('namesUnnamedSource', () => {
  const unnamed = { ...freeSourceFacts, page_text: 'unnamed' as const };

  it('stops a book that would name the source it may not name', () => {
    expect(namesUnnamedSource(unnamed, ['A Project  Gutenberg eBook', 'text'])).toBe(true);
    expect(namesUnnamedSource(unnamed, ['See www.gutenberg.org'])).toBe(true);
  });

  it('lets a book about the printer through, and any book from another source', () => {
    expect(namesUnnamedSource(unnamed, ['Johannes Gutenberg printed it in Mainz.'])).toBe(false);
    expect(namesUnnamedSource(freeSourceFacts, ['Project Gutenberg'])).toBe(false);
  });
});
