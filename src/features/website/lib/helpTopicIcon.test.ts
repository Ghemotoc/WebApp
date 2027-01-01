/**
 * Tests for the icon of a Help section (S1-E20-25): it comes from the pages, whose addresses are the
 * same in every language.
 */
import { describe, expect, it } from 'vitest';

import { helpTopicIcon } from './helpTopicIcon';

describe('helpTopicIcon', () => {
  it.each([
    ['getting-started', 'plant'],
    ['how-to-log-in', 'wrench'],
    ['reporting-and-safety', 'shield'],
    ['rules-walkthrough-3-ratings', 'users_three'],
    ['writers-rights', 'scales'],
  ])('gives the section with %s the icon %s', (page, icon) => {
    expect(helpTopicIcon([page])).toBe(icon);
  });

  it('looks further when the first page is a new one', () => {
    expect(helpTopicIcon(['a-new-page', 'warnings-limits-and-appeals'])).toBe('shield');
  });

  it('gives no icon to a section of new pages only', () => {
    expect(helpTopicIcon(['a-new-page'])).toBeUndefined();
    expect(helpTopicIcon([])).toBeUndefined();
  });
});
