/**
 * Tests for useWebsiteLink (S1-E11-86; LANG-1, LANG-2): a link on a page at "/ro/…" opens the
 * Romanian copy when the page has one, and every other link stays as written.
 * Calls: useWebsiteLink inside a MemoryRouter at the address each test needs.
 */
import { renderHook } from '@testing-library/react';
import type { ReactNode } from 'react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { useWebsiteLink } from './useWebsitePlace';

/**
 * Turns a path into a link from a page at the given address.
 *
 * @param address - the page on screen
 * @param path - the path to link to
 * @returns the link
 */
function linkFrom(address: string, path: string): string {
  const wrapper = ({ children }: { children: ReactNode }) => (
    <MemoryRouter initialEntries={[address]}>{children}</MemoryRouter>
  );
  return renderHook(() => useWebsiteLink(), { wrapper }).result.current(path);
}

describe('links that keep the language of the page', () => {
  it.each([
    ['/contact', '/ro/contact'],
    ['/contact?topic=help', '/ro/contact?topic=help'],
    ['/discover/c/poetry', '/ro/discover/c/poetry'],
    ['/help/reporting', '/ro/help/reporting'],
    ['/legal/terms', '/ro/legal/terms'],
  ])('on a Romanian page %s opens %s', (path, link) => {
    expect(linkFrom('/ro/c/about', path)).toBe(link);
  });

  it.each(['/report', '/sign-up', 'https://example.org/contact', '#'])(
    'on a Romanian page %s stays as written, because it has one address',
    (path) => {
      expect(linkFrom('/ro/c/about', path)).toBe(path);
    },
  );

  it('on an English page and on an app page the link stays as written', () => {
    expect(linkFrom('/c/about', '/contact')).toBe('/contact');
    expect(linkFrom('/library', '/contact')).toBe('/contact');
  });

  it('a language without a contact page of its own keeps the plain address', () => {
    expect(linkFrom('/sv/c/about', '/contact')).toBe('/contact');
    expect(linkFrom('/sv/c/about', '/help')).toBe('/sv/help');
  });
});
