/**
 * The words that stand in for a classic's unknown author follow the page's language (S1-E18-29).
 *
 * What it covers: the covers of the home page in Romanian and, after the language menu switches
 * without a reload, in English. The local seed opens only these two languages; the words of the
 * others are checked in src/lib/classicAuthorName.test.ts.
 * What it calls: the home page, with browse_stories() answered here, so the seed doesn't matter.
 */
import { expect, test } from '@playwright/test';

import { chooseFooterLanguage } from './support/footerLanguage';

/** Six classics without a known author, as browse_stories() answers them. */
const classics = Array.from({ length: 6 }, (_, index) => ({
  id: `00000000-0000-4000-8000-00000000000${String(index)}`,
  slug: `old-text-${String(index)}`,
  title: `Rigveda ${String(index)}`,
  blurb: '',
  writer: {
    handle: 'classics',
    display_name: 'Hindu scripture',
    classic_author: { name: 'Hindu scripture', died_year: null, translator_name: null },
  },
  category_slug: 'poetry',
  language_code: 'ro',
  completion_status: 'completed',
  rating: 'all_ages',
  cover: { kind: 'automatic', design: null, background: null, accent: null },
  chapter_count: 1,
  last_chapter_published_at: '2026-12-24T12:00:00Z',
}));

test('a description in the author’s place follows the language, also after a switch', async ({
  page,
}) => {
  await page.route('**/rest/v1/rpc/browse_stories', (route) =>
    route.fulfill({ json: { total: classics.length, stories: classics, popular_in: null } }),
  );
  await page.goto('/ro');
  await page.getByRole('tab', { name: 'Citește' }).click();
  const main = page.getByRole('main');
  await expect(main.getByText('Text sacru hindus').first()).toBeVisible();
  await expect(main.getByText('Hindu scripture')).toHaveCount(0);

  await chooseFooterLanguage(page, 'English');
  await page.getByRole('tab', { name: 'Read', exact: true }).click();
  await expect(main.getByText('Hindu scripture').first()).toBeVisible();
  await expect(main.getByText('Text sacru hindus')).toHaveCount(0);
});
