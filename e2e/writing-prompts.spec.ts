/**
 * The prompt of the week in a real browser (bundle GAPS-12c; board WritersHub, "Prompt of the
 * week").
 *
 * What it proves:
 * - an admin adds a prompt at /staff/hub and sees it in the list;
 * - the Writers' hub shows it as the prompt of the week; "Another prompt" pages to an earlier
 *   one and back;
 * - "Write from this prompt" opens the new-story screen with the prompt in sight, the story made
 *   there remembers its prompt, and the hub then says one writer tried it;
 * - the hub with the card in and the staff page have no serious axe issue at phone and desktop
 *   width, by day and at night.
 * - an admin adds a campaign prompt with a first and a last day in the second list, and the hub
 *   shows it in a smaller box under the weekly one, in the reader's language, with its last day;
 *   Home keeps the weekly prompt only (S1-E11-104);
 * - a story started from a prompt stands in the row under it once published, and carries the
 *   prompt's tag, a link to the prompt on /prompts/earlier for members and visitors (S1-E11-107; the page
 *   itself is in prompts-page.spec.ts); the writer takes the tag off in the story's settings; a writer whose story could not
 *   keep its prompt is told (S1-E11-105).
 * The database rules (who may write prompts, upcoming prompts hidden, one prompt per story) are
 * in supabase/tests/database/334-writing-prompts.test.sql and
 * 687-prompt-languages-and-campaigns.test.sql; which stories a row shows is in
 * 688-prompt-tag-and-stories.test.sql.
 * Test data: the seed's admin and adult_writer, who both read in Romanian; an earlier prompt
 * made in SQL; everything is removed afterwards (the audit log keeps its rows: append-only).
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen } from './support/accessibility';
import { goToLastNewStoryStep, startNewStory } from './support/newStoryWizard';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const thisWeek = {
  en: 'A letter that arrives too late (e2e).',
  ro: 'O scrisoare care ajunge prea târziu (e2e).',
  tagEn: 'The late letter',
  tagRo: 'Scrisoarea târzie',
};
const earlier = { en: 'The last night train (e2e).', ro: 'Ultimul tren de noapte (e2e).' };
const campaign = {
  en: 'Retell a classic in your own world (e2e).',
  sv: 'Berätta om en klassiker i din egen värld (e2e).',
};
const storyTitle = 'Scrisoarea întârziată (e2e)';

/** The heading of the row under this week's prompt. */
const rowTitle = `Povești pornite de la tema „${thisWeek.tagRo}”`;

/** Publishes the story this spec made, as publishing its first chapter does. */
function publishStory() {
  runSql(`update public.chapters set status = 'published', published_title = 'Unu',
      published_body = 'Text.', published_word_count = 1, first_published_at = now()
      where story_id = (select id from public.stories where title = '${storyTitle}');
    update public.stories set first_published_at = now() where title = '${storyTitle}';`);
}

/** The address name of the story this spec made. */
function storySlug(): string {
  return runSql(`select slug from public.stories where title = '${storyTitle}';`).trim();
}

/** Removes the story and the prompts this spec made. */
function cleanUp() {
  runSql(`delete from public.stories where title = '${storyTitle}';
    delete from public.writing_prompts where prompt_en like '%(e2e).';`);
}

/**
 * Takes the prompts and the campaign loaded for 2027 (S1-E11-104) off the hub, or puts them back,
 * so that this spec's own prompts are the only ones on any date. The day of deletion marks them.
 */
function setLoadedPromptsAside(isAside: boolean) {
  runSql(
    isAside
      ? `update public.writing_prompts set deleted_at = '2001-01-01'
          where deleted_at is null and prompt_en not like '%(e2e).';`
      : `update public.writing_prompts set deleted_at = null where deleted_at = '2001-01-01';`,
  );
}

/** Opens a page as a seed persona, in a fresh browser context. */
async function openAs(browser: Browser, persona: SignInPersonaName, path: string) {
  // Other specs leave a persona reading in English; this one checks the Romanian words, so it
  // sets the language itself instead of counting on what ran before it.
  runSql(`update public.profiles set locale = 'ro' where handle = '${persona}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('the prompt of the week (GAPS-12c)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    setLoadedPromptsAside(true);
    // An earlier prompt, so "Another prompt" has somewhere to go.
    runSql(`insert into public.writing_prompts (prompt_ro, prompt_en, starts_on)
      values ('${earlier.ro}', '${earlier.en}', public.romania_today() - 21);`);
  });
  test.afterAll(() => {
    cleanUp();
    setLoadedPromptsAside(false);
  });

  test('an admin adds this week’s prompt on the staff page', async ({ browser }) => {
    const page = await openAs(browser, 'admin', '/staff/hub');
    await page.setViewportSize({ width: 1440, height: 900 });
    await expect(
      page.getByRole('heading', { level: 1, name: 'Spațiul scriitorilor' }),
    ).toBeVisible();
    await page.getByRole('button', { name: 'Adaugă o temă' }).click();
    // Save stays off until the English words and the day are in.
    await expect(page.getByRole('button', { name: 'Salvează' })).toBeDisabled();
    await page.getByLabel('Tema în engleză').fill(thisWeek.en);
    await page.getByLabel('Tema · Română').fill(thisWeek.ro);
    await page.getByLabel('Nume scurt în engleză').fill(thisWeek.tagEn);
    await page.getByLabel('Nume scurt · Română').fill(thisWeek.tagRo);
    await page.getByLabel('Ziua de început').fill(runSql(`select public.romania_today();`).trim());
    await page.getByRole('button', { name: 'Salvează' }).click();
    const list = page.getByRole('list', { name: 'Teme de scris, de la cea mai nouă' });
    await expect(list.getByText(thisWeek.en)).toBeVisible();
    await expect(list.getByText(earlier.en)).toBeVisible();
    // A second prompt on the same day is refused in plain words.
    await page.getByRole('button', { name: 'Adaugă o temă' }).click();
    await page.getByLabel('Tema în engleză').fill('Twice (e2e).');
    await page.getByLabel('Ziua de început').fill(runSql(`select public.romania_today();`).trim());
    await page.getByRole('button', { name: 'Salvează' }).click();
    await expect(
      page.getByText('O altă temă începe deja în ziua aceea. Alege altă zi.'),
    ).toBeVisible();
    await page.context().close();
  });

  test('a writer pages through the prompts and starts a story from this week’s', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', '/hub');
    await page.setViewportSize({ width: 390, height: 900 });
    const card = page.getByRole('region', { name: 'Tema săptămânii' });
    await expect(card.getByText(thisWeek.ro)).toBeVisible();
    await expect(card.getByText('se încheie în 6 zile')).toBeVisible();
    // Nobody has written from it yet, which one quiet line says.
    await expect(page.getByText('Aici apare prima poveste pornită de la tema asta.')).toBeVisible();
    // "Another prompt" shows the earlier one, which is no longer running, and then wraps round.
    await card.getByRole('button', { name: 'Altă temă' }).click();
    const earlierCard = page.getByRole('region', { name: 'Temă mai veche' });
    await expect(earlierCard.getByText(earlier.ro)).toBeVisible();
    await expect(earlierCard.getByText(/se încheie/)).toHaveCount(0);
    await earlierCard.getByRole('button', { name: 'Altă temă' }).click();
    await expect(card.getByText(thisWeek.ro)).toBeVisible();
    // The new-story screen keeps the prompt in sight.
    await card.getByRole('link', { name: 'Scrie pornind de la temă' }).click();
    await expect(page).toHaveURL(/\/write\/new\?prompt=[0-9a-f-]{36}$/);
    await expect(page.getByText('Scrii pornind de la tema aceasta')).toBeVisible();
    await expect(page.getByText(thisWeek.ro)).toBeVisible();
    await expect(
      page.getByText(`După publicare, povestea poartă eticheta „${thisWeek.tagRo}”`),
    ).toBeVisible();
    await startNewStory(page, { title: storyTitle });
    // The rating and the AI answer sit on the last step (NEWLOOK-7a, board D02).
    await goToLastNewStoryStep(page);
    await page.getByRole('radio', { name: 'Pentru toți', exact: true }).click();
    // Board D07: "Did you use AI?" is a drop-down row (NEWLOOK-7a).
    await page.getByRole('combobox', { name: /Ai folosit AI\?/ }).selectOption('no_ai');
    await page.getByRole('button', { name: 'Creează și scrie primul capitol' }).click();
    await expect(page).toHaveURL(/\/write\/s\/[a-z0-9-]+\/c\/[a-z0-9]{8}$/);
    // The story remembers its prompt, and the hub counts its writer.
    expect(
      runSql(`select prompt_en from public.stories join public.writing_prompts
        on writing_prompts.id = stories.writing_prompt_id where stories.title = '${storyTitle}';`).trim(),
    ).toBe(thisWeek.en);
    await page.goto('/hub');
    await expect(card.getByText('1 scriitor a încercat-o')).toBeVisible();
    await expect(card.getByText('se încheie în 6 zile')).toBeVisible();
    await page.context().close();
  });

  test('a published story stands under its prompt and carries its tag, until the writer takes it off', async ({
    browser,
  }) => {
    publishStory();
    const page = await openAs(browser, 'adult_writer', '/hub');
    await page.setViewportSize({ width: 1440, height: 900 });
    const row = page.getByRole('region', { name: rowTitle, exact: true });
    // Step 1: the row under the prompt, and an empty one under the earlier prompt.
    await expect(
      row.getByRole('link', { name: new RegExp(storyTitle.slice(0, 20)) }),
    ).toBeVisible();
    await page.getByRole('button', { name: 'Altă temă' }).click();
    await expect(page.getByText('Aici apare prima poveste pornită de la tema asta.')).toBeVisible();
    await expect(row).toHaveCount(0);
    // Step 2: the tag on the story's page opens the page of every prompt, on this one.
    await page.goto(`/s/${storySlug()}`);
    const tag = page.getByRole('link', { name: rowTitle });
    await expect(tag).toHaveText(thisWeek.tagRo);
    await tag.click();
    await expect(page).toHaveURL(/\/prompts\/earlier#[0-9a-f-]{36}$/);
    await expect(page.getByRole('region', { name: thisWeek.tagRo, exact: true })).toBeVisible();
    // Step 3: a visitor follows the same tag.
    const visitor = await (await browser.newContext({ locale: 'ro-RO' })).newPage();
    await visitor.goto(`/s/${storySlug()}`);
    await visitor.getByRole('link', { name: rowTitle }).click();
    await expect(visitor).toHaveURL(/\/prompts\/earlier#[0-9a-f-]{36}$/);
    await visitor.context().close();
    // Step 4: the writer takes the tag off in the story's settings.
    await page.goto(`/write/s/${storySlug()}/settings`);
    await page.getByRole('button', { name: 'Scoate eticheta' }).click();
    await expect(page.getByText('Povestea nu mai are eticheta.')).toBeVisible();
    await page.goto(`/s/${storySlug()}`);
    await expect(page.getByRole('heading', { level: 1, name: storyTitle })).toBeVisible();
    await expect(page.getByText(thisWeek.tagRo, { exact: true })).toHaveCount(0);
    await page.context().close();
  });

  test('a link to an earlier prompt opens the hub on it', async ({ browser }) => {
    const earlierId = runSql(
      `select id from public.writing_prompts where prompt_en = '${earlier.en}';`,
    ).trim();
    const page = await openAs(browser, 'adult_writer', `/hub?prompt=${earlierId}`);
    await expect(
      page.getByRole('region', { name: 'Temă mai veche' }).getByText(earlier.ro),
    ).toBeVisible();
    await page.context().close();
  });

  test('a writer is told when the story could not keep its prompt', async ({ browser }) => {
    const promptId = runSql(
      `select id from public.writing_prompts where prompt_en = '${thisWeek.en}';`,
    ).trim();
    const page = await openAs(browser, 'adult_writer', `/write/new?prompt=${promptId}`);
    await page.route('**/rpc/start_story_from_prompt', async (route) => route.abort());
    await startNewStory(page, { title: storyTitle });
    await goToLastNewStoryStep(page);
    await page.getByRole('radio', { name: 'Pentru toți', exact: true }).click();
    await page.getByRole('combobox', { name: /Ai folosit AI\?/ }).selectOption('no_ai');
    await page.getByRole('button', { name: 'Creează și scrie primul capitol' }).click();
    await expect(page).toHaveURL(/\/write\/s\/[a-z0-9-]+\/c\/[a-z0-9]{8}$/);
    await expect(page.getByText(/Povestea e salvată, dar legătura cu tema nu/)).toBeVisible();
    await page.context().close();
  });

  test('an admin adds a campaign prompt, and the hub shows it under the weekly one', async ({
    browser,
  }) => {
    const staffPage = await openAs(browser, 'admin', '/staff/hub');
    await staffPage.setViewportSize({ width: 1440, height: 900 });
    const section = staffPage.getByRole('region', { name: 'Temele campaniilor' });
    await section.getByRole('button', { name: 'Adaugă tema unei campanii' }).click();
    await section.getByLabel('Tema în engleză').fill(campaign.en);
    await section.getByLabel('Limba de lângă engleză').selectOption('sv');
    await section.getByLabel('Tema · Svenska').fill(campaign.sv);
    const today = runSql(`select public.romania_today();`).trim();
    await section.getByLabel('Ziua de început').fill(today);
    // A campaign needs its last day too, and Save says so by staying off.
    await expect(section.getByRole('button', { name: 'Salvează' })).toBeDisabled();
    await section.getByLabel('Ultima zi').fill(today);
    await section.getByRole('button', { name: 'Salvează' }).click();
    const list = section.getByRole('list', { name: 'Temele campaniilor, de la cea mai nouă' });
    await expect(list.getByText(campaign.en)).toBeVisible();
    await expect(list.getByText(/Se citește în engleză în: Română/)).toBeVisible();
    await staffPage.context().close();

    // The hub: Romanian has no words of its own, so the English ones show, marked as English.
    const page = await openAs(browser, 'adult_writer', '/hub');
    const box = page.getByRole('region', { name: /^Campanie · până pe / });
    await expect(box.getByText(campaign.en)).toHaveAttribute('lang', 'en');
    await expect(page.getByRole('region', { name: 'Tema săptămânii' })).toBeVisible();
    await expect(box.getByRole('link', { name: 'Scrie pornind de la temă' })).toHaveAttribute(
      'href',
      /\/write\/new\?prompt=[0-9a-f-]{36}$/,
    );
    // The campaign names no page, so there is no link to one.
    await expect(box.getByRole('link', { name: 'Despre campanie' })).toHaveCount(0);
    // Home keeps the weekly prompt only.
    await page.goto('/');
    await expect(page.getByText(thisWeek.ro)).toBeVisible();
    await expect(page.getByText(campaign.en)).toHaveCount(0);
    await page.context().close();
  });

  for (const view of [
    { persona: 'adult_writer', address: '/hub', width: 390, theme: 'night' },
    { persona: 'adult_writer', address: '/hub', width: 1440, theme: 'light' },
    { persona: 'admin', address: '/staff/hub', width: 390, theme: 'light' },
    { persona: 'admin', address: '/staff/hub', width: 1440, theme: 'night' },
  ] as const) {
    test(`no serious axe issue on ${view.address} at ${view.width} px, ${view.theme}`, async ({
      browser,
    }) => {
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona(view.persona)).session);
      const page = await context.newPage();
      await checkScreen(page, { ...view, language: 'ro' });
      await context.close();
    });
  }
});
