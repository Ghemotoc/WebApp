/**
 * Tests for navigation (S1-E11-100): the footer's columns and the Story Atlas link, which opens the
 * planner for a member and the page about it for a visitor.
 * Calls: linksFor, footerColumns and visitorMenus.
 */
import { describe, expect, it } from 'vitest';

import { footerColumns, linksFor, visitorMenus } from './navigation';

/** The address of Story Atlas in the footer, for a member or a visitor. */
function storyAtlasAddress(isSignedIn: boolean): string | undefined {
  const links = footerColumns.flatMap((column) => linksFor(column.links, isSignedIn));
  return links.find((link) => link.labelKey === 'nav.menu.storyAtlas')?.href;
}

describe('the menu and the footer', () => {
  it('opens the planner for a member and the page about it for a visitor', () => {
    expect(storyAtlasAddress(true)).toBe('/plan');
    expect(storyAtlasAddress(false)).toBe('/c/story-atlas');
  });

  it('shows the same Write links in the menu and in the footer', () => {
    const menu = visitorMenus.find((entry) => entry.labelKey === 'nav.write');
    const column = footerColumns.find((entry) => entry.titleKey === 'nav.write');
    expect(column?.links).toEqual(menu?.links);
  });

  it('leads a visitor to the writing prompts from the Write menu', () => {
    const menu = visitorMenus.find((entry) => entry.labelKey === 'nav.write');
    expect(menu?.links.map((link) => link.href)).toContain('/prompts');
  });

  it('leads a visitor to the page on where to post from the Write menu', () => {
    const menu = visitorMenus.find((entry) => entry.labelKey === 'nav.write');
    expect(menu?.links.map((link) => link.href)).toContain('/c/where-to-post-your-writing');
  });

  it('never lists one address twice in the footer', () => {
    const addresses = footerColumns.flatMap((column) => column.links.map((link) => link.href));
    expect(new Set(addresses).size).toBe(addresses.length);
  });
});
