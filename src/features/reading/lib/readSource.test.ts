/**
 * Tests for where a read started (story PREMIUM-4; board D22, "Where reads come from").
 */
import { afterEach, describe, expect, it } from 'vitest';

import {
  currentReadSource,
  forgetReadPlace,
  readSourceOfPath,
  rememberReadPlace,
} from './readSource';

afterEach(forgetReadPlace);

describe('readSourceOfPath', () => {
  it.each([
    ['/', 'discover'],
    ['/ro/ro', 'discover'],
    ['/discover', 'discover'],
    ['/library/saved', 'discover'],
    ['/hub', 'discover'],
    ['/discover/t/bunici', 'tags'],
    ['/search/tags', 'tags'],
    ['/search', 'search'],
    ['/search/writers', 'search'],
    ['/u/inkwolf', 'profile'],
    ['/forums', 'other'],
  ])('%s counts as %s', (pathname, source) => {
    expect(readSourceOfPath(pathname)).toBe(source);
  });

  it('a story’s own pages never change where the read started', () => {
    expect(readSourceOfPath('/s/statia-meteo/abcd1234')).toBeNull();
    expect(readSourceOfPath('/s/statia-meteo')).toBeNull();
  });
});

describe('currentReadSource', () => {
  it('a tab opened straight on a story counts as a shared link', () => {
    expect(currentReadSource()).toBe('shared_link');
  });

  it('keeps the last page before the story while the reader moves between chapters', () => {
    rememberReadPlace('/search');
    rememberReadPlace('/s/statia-meteo');
    rememberReadPlace('/s/statia-meteo/abcd1234');
    expect(currentReadSource()).toBe('search');
  });
});
