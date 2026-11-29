/** Tests for websiteHost (C04): the profile shows a website the way the board draws it. */
import { describe, expect, it } from 'vitest';

import { websiteHost } from './websiteHost';

describe('websiteHost', () => {
  it('shows the host alone for a home page, without www', () => {
    expect(websiteHost('https://www.inkwolf.ro/')).toBe('inkwolf.ro');
    expect(websiteHost('http://inkwolf.ro')).toBe('inkwolf.ro');
  });

  it('keeps a path, without its last slash', () => {
    expect(websiteHost('https://inkwolf.ro/carti/')).toBe('inkwolf.ro/carti');
  });

  it('shows an address it cannot read as it is', () => {
    expect(websiteHost('not an address')).toBe('not an address');
  });
});
