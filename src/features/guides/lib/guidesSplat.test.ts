/**
 * Unit tests for which Guides page an address asks for (stories GUIDES-2 and GUIDES-3).
 */
import { describe, expect, it } from 'vitest';

import { guidesPageOf } from './guidesSplat';

describe('guidesPageOf', () => {
  it('reads the Guides home, an author, an area and a guide', () => {
    expect(guidesPageOf('')).toEqual({ page: 'home' });
    expect(guidesPageOf('authors/robert')).toEqual({ page: 'author', authorKey: 'robert' });
    expect(guidesPageOf('start/')).toEqual({ page: 'area', areaKey: 'start' });
    expect(guidesPageOf('start/how-to-start-a-story')).toEqual({
      page: 'guide',
      areaKey: 'start',
      guideKey: 'how-to-start-a-story',
    });
  });

  it('answers null for an address no Guides page has', () => {
    expect(guidesPageOf('authors')).toBeNull();
    expect(guidesPageOf('start/a/b')).toBeNull();
  });
});
