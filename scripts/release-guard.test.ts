/**
 * Tests public/release-guard.js, the script that loads a page again when one of its own files is
 * missing during a release (story S1-E1-15).
 *
 * Why here: the file is plain JavaScript outside src/, loaded by index.html, so nothing imports it.
 * This test runs its text against a pretend window and document, in plain Node. The real browser
 * is e2e/release-guard.spec.ts.
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

const script = readFileSync(
  fileURLToPath(new URL('../public/release-guard.js', import.meta.url)),
  'utf8',
);

/** Stands in for the browser's Element, so the script can tell a file from the window. */
class PretendElement {
  tagName: string;
  type: string;
  rel: string;
  constructor(tagName: string, { type = '', rel = '' } = {}) {
    this.tagName = tagName;
    this.type = type;
    this.rel = rel;
  }
}

const appScript = new PretendElement('SCRIPT', { type: 'module' });
const styleSheet = new PretendElement('LINK', { rel: 'stylesheet' });

/** What a pretend tab is like; the memory is passed in to act out the same tab loading again. */
interface PretendTab {
  memory?: Map<string, string>;
  isOnline?: boolean;
  hasAppStarted?: boolean;
  isStorageBlocked?: boolean;
}

/**
 * Loads the script in a pretend tab.
 *
 * @param tab - what the tab is like
 * @returns the reload counter and ways to act out what happens in the tab
 */
function openPage(tab: PretendTab = {}) {
  const { memory = new Map<string, string>(), isOnline = true, hasAppStarted = false } = tab;
  const state = { hasAppStarted };
  const pretendNavigator = { onLine: isOnline };
  const listeners = new Map<string, (event: { target?: unknown }) => void>();
  const reload = vi.fn();
  const pretendWindow = {
    addEventListener: (name: string, listener: (event: { target?: unknown }) => void) =>
      listeners.set(name, listener),
    setTimeout: (task: () => void, wait: number) => setTimeout(task, wait),
    location: { reload },
    sessionStorage: {
      getItem: (key: string) => {
        if (tab.isStorageBlocked) throw new Error('Storage is blocked.');
        return memory.get(key) ?? null;
      },
      setItem: (key: string, value: string) => memory.set(key, value),
    },
  };
  const pretendDocument = { getElementById: () => (state.hasAppStarted ? null : {}) };
  new Function('window', 'document', 'navigator', 'Element', script)(
    pretendWindow,
    pretendDocument,
    pretendNavigator,
    PretendElement,
  );
  return {
    reload,
    failFile: (target: unknown) => listeners.get('error')?.({ target }),
    failLaterFile: () => listeners.get('vite:preloadError')?.({}),
    drawApp: () => void (state.hasAppStarted = true),
    typeSomething: () => listeners.get('input')?.({}),
    loseConnection: () => void (pretendNavigator.onLine = false),
  };
}

describe('public/release-guard.js', () => {
  beforeEach(() => void vi.useFakeTimers());
  afterEach(() => void vi.useRealTimers());

  it('loads the page again a second after a needed file failed', () => {
    const page = openPage();
    page.failFile(appScript);
    vi.advanceTimersByTime(999);
    expect(page.reload).not.toHaveBeenCalled();
    vi.advanceTimersByTime(1);
    expect(page.reload).toHaveBeenCalledTimes(1);
  });

  it('does the same for the style sheet and for a file the starting app asks for', () => {
    const styled = openPage();
    styled.failFile(styleSheet);
    const started = openPage();
    started.failLaterFile();
    vi.runAllTimers();
    expect(styled.reload).toHaveBeenCalledTimes(1);
    expect(started.reload).toHaveBeenCalledTimes(1);
  });

  it('waits longer each time and stops after four tries', () => {
    const memory = new Map<string, string>();
    const waited = [1000, 5000, 10_000, 20_000].map((wait) => {
      const page = openPage({ memory });
      page.failFile(appScript);
      vi.advanceTimersByTime(wait - 1);
      const loadedEarly = page.reload.mock.calls.length;
      vi.advanceTimersByTime(1);
      return [loadedEarly, page.reload.mock.calls.length];
    });
    expect(waited).toEqual([
      [0, 1],
      [0, 1],
      [0, 1],
      [0, 1],
    ]);
    const fifth = openPage({ memory });
    fifth.failFile(appScript);
    vi.advanceTimersByTime(60_000);
    expect(fifth.reload).not.toHaveBeenCalled();
  });

  it('keeps the page when somebody types while it waits, and notes no try', () => {
    const memory = new Map<string, string>();
    const page = openPage({ memory });
    page.failFile(styleSheet);
    page.drawApp();
    page.typeSomething();
    vi.runAllTimers();
    expect(page.reload).not.toHaveBeenCalled();
    expect(memory.size).toBe(0);
  });

  it('keeps the page when somebody typed before the file failed', () => {
    const page = openPage();
    page.typeSomething();
    page.failFile(styleSheet);
    vi.runAllTimers();
    expect(page.reload).not.toHaveBeenCalled();
  });

  it('loads once when the app draws without its style sheet and nobody types', () => {
    const page = openPage();
    page.failFile(styleSheet);
    page.drawApp();
    vi.runAllTimers();
    expect(page.reload).toHaveBeenCalledTimes(1);
  });

  it('keeps the page when the connection drops while it waits, and notes no try', () => {
    const memory = new Map<string, string>();
    const page = openPage({ memory });
    page.failFile(appScript);
    page.loseConnection();
    vi.runAllTimers();
    expect(page.reload).not.toHaveBeenCalled();
    expect(memory.size).toBe(0);
  });

  it.each([
    ['a file that was only asked for early', {}, new PretendElement('LINK', { rel: 'preload' })],
    ['an error in the code', {}, {}],
    ['a visitor without a connection', { isOnline: false }, appScript],
    ['an app that has already drawn', { hasAppStarted: true }, appScript],
    ['a browser that blocks storage', { isStorageBlocked: true }, appScript],
  ])('leaves the page alone for %s', (_case, tab, target) => {
    const page = openPage(tab);
    page.failFile(target);
    vi.runAllTimers();
    expect(page.reload).not.toHaveBeenCalled();
  });
});
