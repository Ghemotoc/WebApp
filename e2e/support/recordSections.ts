/**
 * Opens a folding section on a staff record page (story S1-E11-48) when it is closed.
 *
 * Which sections are open is remembered per staff member, and specs share the seed personas, so a
 * spec never assumes a section's state: it opens the one it needs, and never closes one another
 * spec relies on. Who calls it: specs that use a section that starts closed, such as a case's
 * Account history and Statement preview.
 */
import { expect, type Page } from '@playwright/test';

/**
 * Opens the section whose heading button carries this name, if it isn't open already.
 *
 * @param page - the record page
 * @param title - the section's name, for example "Account history"
 */
export async function openRecordSection(page: Page, title: string): Promise<void> {
  const button = page.getByRole('button', { name: title, exact: true });
  // Step 1: wait for the section, then open it only when it is closed.
  await expect(button).toBeVisible();
  if ((await button.getAttribute('aria-expanded')) === 'false') await button.click();
  await expect(button).toHaveAttribute('aria-expanded', 'true');
}
