/**
 * Tests for reading the address staff paste into "Add a page" (bundle SEO-META-1).
 */
import { describe, expect, it } from 'vitest';

import { addressFromTyped, listedPagePaths } from './pageSearchCatalogue';

describe('addressFromTyped', () => {
  it('takes a whole link or a path alike', () => {
    expect(addressFromTyped('https://site.example/discover/g/Fantasy/')).toBe(
      '/discover/g/fantasy',
    );
    expect(addressFromTyped('discover/t/family')).toBe('/discover/t/family');
    expect(addressFromTyped('  ')).toBe('');
  });
});

describe('listedPagePaths', () => {
  it('lists the fixed pages first, then saved and added pages once each, by address', () => {
    const paths = listedPagePaths(['/discover/t/family', '/discover'], ['/discover/g/fantasy']);
    expect(paths[0]).toBe('/discover');
    expect(paths.slice(-2)).toEqual(['/discover/g/fantasy', '/discover/t/family']);
    expect(paths.filter((path) => path === '/discover')).toHaveLength(1);
  });
});
