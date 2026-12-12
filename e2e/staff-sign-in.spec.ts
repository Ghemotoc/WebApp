/**
 * The staff sign-in page in a real browser (board S13-StaffSignIn, canvas Version 60, NEWLOOK-14).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - a visitor at any staff address lands on /staff/sign-in, and the address asked for is kept so
 *   signing in returns there (S13: "After signing in, it returns to that address");
 * - the page shows the board's parts: the Staff kicker, "Sign in", the work-account line with its
 *   "Why only Google" tip, "Continue with Google", the 12-hour line, the closed "Stuck?" fold and
 *   the "Member log-in" link in the bar;
 * - "Continue with Google" leaves for Google in the staff mode, so a member account that comes
 *   back is refused on this page (socialReturn.ts case 3d, unit-tested in socialReturn.test.ts);
 * - ?account=not-staff shows "That isn't a … account";
 * - someone already signed in as staff goes straight on to Today;
 * - the page passes axe and doesn't scroll sideways at 390, 768 and 1440 px, light and night,
 *   Romanian and English.
 * Test data: seed personas only. Google itself is never reached: its address is answered here.
 */
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

test.describe('the staff sign-in page (board S13)', () => {
  test.beforeEach(async ({ page }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  });

  test('a visitor at a staff address lands here, and the address is kept for after Google', async ({
    page,
  }) => {
    await page.goto('/staff/moderation?tier=1');
    await expect(page).toHaveURL(/\/staff\/sign-in$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Sign in' })).toBeVisible();
    const kept = await page.evaluate(() => sessionStorage.getItem('staff-sign-in-return'));
    expect(kept).toBe('/staff/moderation?tier=1');
    // No staff frame: no staff menu and no find field for a visitor.
    await expect(page.getByRole('navigation', { name: 'Staff' })).toHaveCount(0);
  });

  test('the page shows the board’s parts, with the help folded away', async ({ page }) => {
    await page.goto('/staff/sign-in');
    const box = page.getByRole('region', { name: 'Staff sign-in' });
    await expect(box.getByText(/^With the .+ Google account$/)).toBeVisible();
    await expect(box.getByRole('button', { name: 'Why only Google' })).toBeVisible();
    await expect(box.getByRole('button', { name: 'Continue with Google' })).toBeVisible();
    await expect(box.getByText('Signed in for 12 hours on this device')).toBeVisible();
    // The fold starts closed and opens on a press.
    const stuck = box.getByRole('button', { name: 'Stuck?' });
    await expect(stuck).toHaveAttribute('aria-expanded', 'false');
    await stuck.click();
    await expect(box.getByText('New or lost phone.')).toBeVisible();
    // The way out for a member who landed here by mistake.
    await expect(page.getByRole('link', { name: 'Member log-in' })).toHaveAttribute(
      'href',
      '/sign-in',
    );
    await expect(page.getByRole('alert')).toHaveCount(0);
  });

  test('Continue with Google leaves in the staff mode', async ({ page }) => {
    // Google is never reached: Supabase Auth's authorize address is answered here instead.
    let authorizeAddress = '';
    await page.route('**/auth/v1/authorize**', async (route) => {
      authorizeAddress = route.request().url();
      await route.fulfill({ status: 200, contentType: 'text/html', body: '<p>Google</p>' });
    });
    await page.goto('/staff/sign-in');
    await page.getByRole('button', { name: 'Continue with Google' }).click();
    await expect.poll(() => authorizeAddress).toContain('provider=google');
    const redirectTo = new URL(authorizeAddress).searchParams.get('redirect_to') ?? '';
    expect(new URL(redirectTo).searchParams.get('mode')).toBe('staff');
  });

  test('an account that isn’t staff is told so after coming back', async ({ page }) => {
    await page.goto('/staff/sign-in?account=not-staff');
    const alert = page.getByRole('alert');
    await expect(alert).toContainText(/That isn’t a .+ account/);
    await expect(alert).toContainText('Sign in with the work account, or use the member log-in.');
    await expect(page.getByRole('button', { name: 'Continue with Google' })).toBeEnabled();
  });

  test('someone already signed in as staff goes straight on to Today', async ({ page }) => {
    runSql(`update public.profiles set locale = 'en' where handle = 'admin';`);
    await useSessionInBrowser(page.context(), (await signInPersona('admin')).session);
    await page.goto('/staff/sign-in');
    await expect(page).toHaveURL(/\/staff$/);
    await expect(page.getByRole('navigation', { name: 'Staff' })).toBeVisible();
  });

  for (const view of everyView(['/staff/sign-in?account=not-staff'])) {
    test(`axe: the staff sign-in page at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view, async (reached) => {
        await expect(reached.getByRole('heading', { level: 1 })).toBeVisible();
      });
    });
  }
});
