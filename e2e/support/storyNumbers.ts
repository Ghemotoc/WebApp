/**
 * Reads the story page's numbers (S1-E20-13, board R8-StoryPage): the list named "Story numbers"
 * under the title says "15 chapters · 32,400 words · 3,912 reads · 640 likes"; a reader sees a
 * total from the first one on (S1-E20-02).
 *
 * Who calls it: the e2e specs that check a story's numbers (story-likes, ranking).
 * What it calls: Playwright locators only.
 */
import { type Locator, type Page } from '@playwright/test';

/**
 * One fact of the numbers, such as "12 reads".
 *
 * @param page - a story page
 * @param word - what it counts, as it reads in the page's language ("read", "like")
 * @returns the list item
 */
export function storyNumber(page: Page, word: string): Locator {
  return page
    .getByRole('list', { name: 'Story numbers' })
    .getByRole('listitem')
    .filter({ hasText: word });
}
