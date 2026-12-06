/**
 * writingRows: how a spec reaches a story's own pages from Writing (/write) since board D01
 * (NEWLOOK-7a).
 *
 * Board D01 draws each story as a row with only "Open", "Chapters", "See all stats", "Write
 * chapter one" or "Continue chapter n"; "Story settings" lives on the story's Chapters page (board
 * D03). Every row's title links to that page, so a spec clicks the title, then the link there.
 * Who calls it: the specs that start on Writing and need Story settings (story-settings,
 * story-visibility, epic-s1-e12, story-languages-writer, atlas-at-a-glance).
 */
import type { Locator, Page } from '@playwright/test';

/**
 * The row of one story on Writing.
 *
 * @param page - a page showing /write
 * @param title - the story's title, the row's accessible name
 * @returns the row's article
 */
export function storyRow(page: Page, title: string): Locator {
  return page.getByRole('article', { name: title });
}

/**
 * Opens a story's Story settings from Writing: the row's title, then "Story settings" on the
 * Chapters page.
 *
 * @param page - a page showing /write
 * @param title - the story's title
 * @returns when Story settings has opened
 */
export async function openStorySettingsFromWriting(page: Page, title: string): Promise<void> {
  // Step 1: the row's title opens the story's Chapters page (board D03).
  await storyRow(page, title).getByRole('link', { name: title, exact: true }).click();
  await page.waitForURL(/\/write\/s\/[^/]+\/chapters$/);
  // Step 2: Chapters holds the way into Story settings.
  await page.getByRole('main').getByRole('link', { name: 'Story settings' }).click();
  await page.waitForURL(/\/write\/s\/[^/]+\/settings$/);
}
