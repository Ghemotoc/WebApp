/**
 * The "Is someone in danger right now?" block in a real browser (story S1-E10-13a).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - adult_writer (Romania) sees 112, Telefonul Copilului 116 111 and Ora de Net in the report
 *   dialog, each from the database, with "Official site" links that open in a new tab;
 * - a signed-out visitor from Great Britain (faked connection) sees British contacts on
 *   /legal/contact, and "Wrong country?" switches to Romania;
 * - a visitor from a country with no row (Japan) sees "Call your local emergency number", the
 *   two international directories (Child Helpline International, INHOPE) and
 *   the gap is counted for staff;
 * - "Wrong country?" on /report offers exactly the countries that have contacts in the database,
 *   by name after Romania, and each one shows its own emergency number (S1-E10-38);
 * - on a phone the number is a tel: link, on a desktop plain text;
 * - /legal/contact with the block passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Test data: seed personas; the Japan gap row is removed afterwards.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** Opens an address in English, with the connection's country faked for the local server. */
async function openFrom(page: Page, country: string, address: string) {
  await page.setExtraHTTPHeaders({ 'X-Fake-Country': country });
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto(address);
}

test.describe('safety contacts (S1-E10-13a)', () => {
  test.describe.configure({ mode: 'serial' });
  test.afterAll(() => {
    runSql(`delete from public.safety_contact_gaps where country_code = 'JP';
      update public.profiles set locale = 'ro' where handle = 'adult_writer';`);
  });

  test('adult_writer sees Romania’s contacts in the report dialog', async ({ page }) => {
    await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
    runSql(`update public.profiles set locale = 'en' where handle = 'adult_writer';`);
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto('/design#report');
    await page.getByRole('button', { name: 'Report @adult_writer' }).click();
    const block = page.getByRole('region', { name: 'Is someone in danger right now?' });
    await expect(block).toContainText('Contacts for Romania');
    await expect(block).toContainText('112');
    await expect(block).toContainText('Telefonul Copilului');
    await expect(block).toContainText('116 111');
    await expect(block).toContainText('Mon to Fri 10:00 to 20:00');
    // Telefonul Copilului is also the youth crisis line, and its number stands once (S1-E10-46).
    await expect(block.getByText('116 111')).toHaveCount(1);
    const site = block.getByRole('link', { name: /Official site: Telefonul Copilului/ });
    await expect(site).toHaveAttribute('href', 'https://www.telefonulcopilului.ro');
    await expect(site).toHaveAttribute('target', '_blank');
    await expect(site).toHaveAttribute('rel', 'noopener noreferrer');
    await expect(block).toContainText('Ora de Net');
    // No adult-only line (decided 23 Oct 2026, Q9a) and the number is text on a desktop.
    await expect(block).not.toContainText('Alianța Română');
    await expect(block.getByRole('link', { name: /^Call / })).toHaveCount(0);
  });

  test('a signed-out visitor from Great Britain sees British contacts and can switch country', async ({
    page,
  }) => {
    await openFrom(page, 'GB', '/legal/contact');
    const block = page.getByRole('region', { name: 'Is someone in danger right now?' });
    await expect(block).toContainText('Contacts for United Kingdom');
    await expect(block).toContainText('999');
    await block.getByRole('combobox', { name: 'Wrong country?' }).selectOption('RO');
    await expect(block).toContainText('Contacts for Romania');
    await expect(block).toContainText('116 111');
  });

  test('a visitor from a country with no row sees the fallback and the gap is counted', async ({
    page,
  }) => {
    const before = Number(
      runSql(
        `select coalesce(sum(times_seen), 0) from public.safety_contact_gaps where country_code = 'JP'`,
      ),
    );
    await openFrom(page, 'JP', '/legal/contact');
    const block = page.getByRole('region', { name: 'Is someone in danger right now?' });
    await expect(block).toContainText('Call the local emergency number.');
    await expect(block).toContainText('No checked contacts for this country yet.');
    // The two international directories, checked by SAFETY on 24 Dec 2026 (S1-E10-37).
    await expect(block).toContainText('International directories, checked 24 December 2026:');
    await expect(
      block.getByRole('link', { name: /Child Helpline International: find a child helpline/ }),
    ).toHaveAttribute('href', 'https://childhelplineinternational.org/helplines/');
    await expect(
      block.getByRole('link', { name: /INHOPE: find your national hotline/ }),
    ).toHaveAttribute('href', 'https://inhope.org');
    await expect
      .poll(() =>
        Number(
          runSql(
            `select coalesce(sum(times_seen), 0) from public.safety_contact_gaps where country_code = 'JP'`,
          ),
        ),
      )
      .toBe(before + 1);
  });

  for (const language of ['en', 'ro']) {
    test(`every country with contacts can be picked on /report and shows its emergency number, ${language}`, async ({
      page,
    }) => {
      // Step 1: what the database has: "SE|112", one line per country, its first emergency number.
      // ZZ holds the international directories, which are not a country.
      const rows = runSql(`select distinct on (country_code) country_code,
          coalesce(phone_number, '') from public.safety_contacts
        where country_code <> 'ZZ'
        order by country_code, (kind = 'emergency' and phone_number is not null) desc, position`);
      const numberByCountry = new Map(
        rows.split('\n').map((row) => row.split('|') as [string, string]),
      );

      // Step 2: the list offers the same countries, Romania first and the others by name.
      await page.addInitScript(([key, value]) => localStorage.setItem(key, value), [
        LANGUAGE_STORAGE_KEY,
        language,
      ] as const);
      await page.goto('/report');
      const picker = page.locator('#safety-country');
      await expect(picker).toBeVisible();
      const options = await picker.locator('option:not([value=""])').evaluateAll((list) =>
        list.map((option) => ({
          code: (option as HTMLOptionElement).value,
          name: option.textContent ?? '',
        })),
      );
      expect(options.map((option) => option.code).sort()).toEqual([...numberByCountry.keys()]);
      expect(options[0]?.code).toBe('RO');
      const otherNames = options.slice(1).map((option) => option.name);
      expect(otherNames).toEqual(
        [...otherNames].sort((first, second) => first.localeCompare(second, language)),
      );

      // Step 3: each country shows its own emergency number, the first of the notes.
      for (const { code, name } of options) {
        await picker.selectOption(code);
        const firstNote = page
          .getByRole('listitem')
          .filter({ hasText: new RegExp(`^${numberByCountry.get(code)}.*${name}`) });
        await expect(firstNote.first(), `${code} shows its emergency number`).toBeVisible();
      }
    });
  }

  test('on a phone the number is a tappable link', async ({ browser }) => {
    const phone = await browser.newContext({
      viewport: { width: 390, height: 844 },
      isMobile: true,
      hasTouch: true,
    });
    const page = await phone.newPage();
    await openFrom(page, 'RO', '/legal/contact');
    const block = page.getByRole('region', { name: 'Is someone in danger right now?' });
    await expect(
      block.getByRole('link', { name: 'Call Telefonul Copilului on 116 111' }),
    ).toHaveAttribute('href', 'tel:116111');
    await phone.close();
  });

  for (const view of everyView(['/legal/contact'])) {
    test(`axe: ${view.address} with the block at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await page.setExtraHTTPHeaders({ 'X-Fake-Country': 'RO' });
      await checkScreen(page, view);
      await expect(page.getByText('116 111').first()).toBeVisible();
    });
  }
});
