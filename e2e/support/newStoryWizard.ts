/**
 * newStoryWizard: moves through the new story steps in a test (NEWLOOK-7a, boards D16, D02 and
 * D17; the five steps since CALM-9).
 *
 * Who uses it: every spec that starts a story at /write/new. The form shows one step at a time
 * under the step row: 1 Category and language, 2 The basics (The book for poetry), 3 Cover, 4 Who
 * can read it, 5 Labels, rating and AI. Only step 5 has "Create and write chapter one", so a spec
 * starts with startNewStory() (steps 1 and 2) and then calls goToNewStoryStep() or
 * goToLastNewStoryStep() to reach the step that holds its next field.
 */
import { expect, type Page } from '@playwright/test';

/** The five steps' names in English, in order (writing.json › newStory.steps). */
export const newStorySteps = [
  'Category and language',
  'The basics',
  'Cover',
  'Who can read it',
  'Labels, rating and AI',
] as const;

/** The open step's name in the step row ("Steps to start a story"). */
export function openNewStoryStep(page: Page) {
  return page.locator('ol li[aria-current="step"] b');
}

/** The form foot's Next, in English or Romanian. */
function nextButton(page: Page) {
  return page.getByRole('button', { name: /^(Next|Mai departe)$/ });
}

/** What a spec gives startNewStory(). */
export interface NewStoryStart {
  title: string;
  /** Required since NEWLOOK-7a; a plain line is filled in when a spec doesn't care. */
  blurb?: string;
  /** The category card's name as the page shows it; Fiction when a spec doesn't care. */
  category?: string;
  /** A language to type into "Language of the story" ("Romanian (ro)"); the site's otherwise. */
  language?: string;
}

/**
 * Fills step 1 (the category card and, if given, the language), presses Next, then fills the
 * title and the blurb of step 2. Works in English and Romanian.
 *
 * @param page - the page on /write/new, with step 1 open
 * @param start - the title and, optionally, the blurb, category and language
 */
export async function startNewStory(page: Page, start: NewStoryStart) {
  // Step 1: the category, nothing picked at first (FORMS-1), and the language.
  const cards = page.getByRole('radiogroup', { name: /^(What are you writing\?|Ce scrii\?)$/ });
  const category = start.category ?? '(Fiction|Ficțiune)';
  await cards.getByRole('radio', { name: new RegExp(`^${category}`) }).click();
  if (start.language !== undefined) {
    await page.getByLabel(/^(Language of the story|Limba poveștii)$/).fill(start.language);
  }
  await nextButton(page).click();
  // Step 2: the title and the blurb (named for a book on poetry, board D17).
  await page.getByRole('textbox', { name: /^(Title|Titlu)/ }).fill(start.title);
  await page
    .getByRole('textbox', { name: /^(Blurb|About the poems|Descriere scurtă|Despre poezii)$/ })
    .fill(start.blurb ?? 'A short line about who it is about and what happens.');
}

/**
 * Presses Next until the named step is open. A step only opens after the ones before it.
 *
 * @param page - the page on /write/new, in English, past startNewStory()
 * @param stepTitle - the step to open
 */
export async function goToNewStoryStep(page: Page, stepTitle: (typeof newStorySteps)[number]) {
  const openStep = openNewStoryStep(page);
  for (let presses = 0; presses < newStorySteps.length; presses += 1) {
    const openNow = await openStep.textContent();
    if (openNow === stepTitle) return;
    await nextButton(page).click();
    // Wait for the next step to open before looking again (a mistake keeps it here).
    await expect(openStep).not.toHaveText(openNow ?? '');
  }
  await expect(openStep).toHaveText(stepTitle);
}

/**
 * Opens the last step, where the rating, the AI answer and "Create and write chapter one" are.
 * Works in English and Romanian: it presses Next until there is none left.
 *
 * @param page - the page on /write/new, past startNewStory()
 */
export async function goToLastNewStoryStep(page: Page) {
  const openStep = openNewStoryStep(page);
  for (let presses = 0; presses < newStorySteps.length; presses += 1) {
    // The last step's main button creates the story, so stop once Next is gone.
    if ((await nextButton(page).count()) === 0) return;
    const openNow = await openStep.textContent();
    await nextButton(page).click();
    await expect(openStep).not.toHaveText(openNow ?? '');
  }
}
