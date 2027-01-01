/**
 * Tests for the script that asks early for the first page's files (SPEED-2): which files it asks
 * for, and that the few rules it repeats from the app (it runs before the app, so it can import
 * nothing) stay the same as the app's own.
 */
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

import { afterEach, describe, expect, it, vi } from 'vitest';

import { touchFirstQuery } from '@/features/trial/lib/touchFirstDevice';
import { AUTH_SESSION_STORAGE_KEY } from '@/lib/auth-session-key';
import { LANGUAGE_STORAGE_KEY, startingLanguageOf } from '@/lib/language-preference';

/** The script as it is written, before the build fills in its list. */
const scriptSource = readFileSync(resolve(process.cwd(), 'server/start-files.browser.js'), 'utf8');

/** The text files each language of the small list needs, in the order the script asks for them. */
const textsOf: Partial<Record<string, string[]>> = {
  en: ['/assets/english.js'],
  ro: ['/assets/romanian.js'],
  sv: ['/assets/swedish.js', '/assets/english.js'],
  nb: ['/assets/norwegian.js', '/assets/english.js'],
};

/** A small list in the shape startFilesListOf() makes (server/start-files.ts). */
const list = {
  sets: ['english', 'help words', 'member', 'touch', 'visitor', 'romanian', 'swedish', 'norwegian'],
  languages: ['en', 'ro', 'sv', 'nb'],
  texts: { ro: [5], en: [0], sv: [6], nb: [7] },
  everyPage: [{ who: 'touch', sets: [3] }],
  pages: [
    {
      address: '^/help/?$',
      groups: [
        { who: 'always', sets: [1, 1] },
        { who: 'member', sets: [2] },
        { who: 'visitor', sets: [4] },
      ],
    },
  ],
};

/** A browser on one page, with what it keeps, the languages it asks for and its kind of device. */
interface FakeVisit {
  path?: string;
  kept?: Record<string, string>;
  browserLanguages?: string[];
  isTouchOnly?: boolean;
}

/**
 * Runs the script in a stand-in browser.
 *
 * @returns the files it asked for, in order
 */
function filesAskedFor(visit: FakeVisit): string[] {
  const asked: string[] = [];
  const window = {
    location: new URL(visit.path ?? '/help', 'https://example.test'),
    localStorage: { getItem: (key: string) => visit.kept?.[key] ?? null },
    matchMedia: (query: string) => ({
      matches: visit.isTouchOnly === true && query === touchFirstQuery,
    }),
  };
  const document = {
    createElement: () => ({ href: '' }),
    head: { appendChild: (link: { href: string }) => asked.push(link.href) },
  };
  const navigator = { languages: visit.browserLanguages ?? ['en-GB'] };
  const script = scriptSource.replace('= START_FILES_LIST', () => `= ${JSON.stringify(list)}`);
  const run = new Function('window', 'document', 'navigator', script);
  run(window, document, navigator);
  return asked;
}

afterEach(() => vi.unstubAllGlobals());

describe('the script that asks early for the first page', () => {
  it("asks for the page's files once each, with the English texts", () => {
    expect(filesAskedFor({})).toEqual([
      '/assets/english.js',
      '/assets/help.js',
      '/assets/words.js',
      '/assets/visitor.js',
    ]);
  });

  it("asks for a member's files when a session is kept, and for the phone side on a phone", () => {
    const kept = { [AUTH_SESSION_STORAGE_KEY]: '{}' };
    expect(filesAskedFor({ kept, isTouchOnly: true })).toEqual([
      '/assets/english.js',
      '/assets/touch.js',
      '/assets/help.js',
      '/assets/words.js',
      '/assets/member.js',
    ]);
  });

  it('asks only for the texts on a page it has no list for', () => {
    expect(filesAskedFor({ path: '/settings' })).toEqual(['/assets/english.js']);
  });

  it('asks for the language the address names, with English behind it (S1-E18-25)', () => {
    const kept = { [LANGUAGE_STORAGE_KEY]: 'en' };
    expect(filesAskedFor({ path: '/sv/settings', kept })).toEqual([
      '/assets/swedish.js',
      '/assets/english.js',
    ]);
  });

  it.each<FakeVisit>([
    { path: '/help', browserLanguages: ['ro-RO', 'en'] },
    { path: '/help', browserLanguages: ['nl', 'en', 'ro'] },
    { path: '/help', browserLanguages: ['nl'] },
    { path: '/help', browserLanguages: ['sv-SE', 'en'] },
    { path: '/help', browserLanguages: ['no'] },
    { path: '/help', browserLanguages: ['nn-NO', 'ro'] },
    { path: '/help', kept: { [LANGUAGE_STORAGE_KEY]: 'ro' }, browserLanguages: ['sv'] },
    { path: '/ro/help', browserLanguages: ['en'] },
    { path: '/ro/help', kept: { [LANGUAGE_STORAGE_KEY]: 'en' } },
    { path: '/class?lang=ro&open-in=ro', kept: { [LANGUAGE_STORAGE_KEY]: 'en' } },
    { path: '/class?open-in=sv', browserLanguages: ['en'] },
    { path: '/class?open-in=xx', browserLanguages: ['ro'] },
    // A shared link words its preview only (S1-E18-35).
    { path: '/class?lang=ro', browserLanguages: ['en'] },
    { path: '/ro', kept: { [LANGUAGE_STORAGE_KEY]: 'en' } },
    { path: '/help', kept: { [LANGUAGE_STORAGE_KEY]: 'ro' } },
    { path: '/help', kept: { [LANGUAGE_STORAGE_KEY]: 'unknown' }, browserLanguages: ['ro'] },
  ])('starts in the language the app starts in: %o', (visit) => {
    // The app's own rule, in the same browser.
    vi.stubGlobal('window', {
      localStorage: { getItem: (key: string) => visit.kept?.[key] ?? null },
    });
    const language = startingLanguageOf(visit.path ?? '', visit.browserLanguages ?? ['en-GB']);
    // Exactly that language's texts, never both English and Romanian (SPEED-3); the later languages
    // have English behind them.
    const texts = filesAskedFor(visit).filter((file) =>
      /english|romanian|swedish|norwegian/.test(file),
    );
    expect(texts).toEqual(textsOf[language]);
  });
});
