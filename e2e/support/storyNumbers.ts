/**
 * Reads the story page's numbers (NEWLOOK-5a, board B01 `.dl`): the group named "Story numbers"
 * holds a description list of Reads, Likes and Updates (or Last chapter); a reader sees a total
 * from the first one on (S1-E20-02).
 *
 * Who calls it: the e2e specs that check a story's numbers (story-likes, ranking, epic-s1-e5).
 * What it calls: Playwright locators only.
 */
import { type Locator, type Page } from '@playwright/test';

/**
 * The value beside one label of the story numbers, such as "Reads" → "12".
 *
 * @param page - a story page
 * @param label - the row's label as it reads in the page's language
 * @returns the dd beside that dt
 */
export function storyNumber(page: Page, label: string): Locator {
  return page
    .getByRole('group', { name: 'Story numbers' })
    .getByRole('term')
    .filter({ hasText: label })
    .locator('xpath=following-sibling::dd[1]');
}
