/**
 * The staff Metrics page in a real browser (story S1-E15-02; board AdminMetrics, screen 8.7).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - the owner sees the three numbers with their targets and progress bars, the return rate
 *   labelled an approximation, and members and writers by country (criteria 1 and 2);
 * - growth over time comes first: six graphs, the range, total or new, a number on the arrow keys
 *   and the same numbers as a table (GROWTH-STATS-1);
 * - how regularly members post comes next: five numbers with their weeks, a share with both its
 *   numbers, "No number yet" for a share of nobody, and a table (S1-E15-07);
 * - a first piece without a comment is listed with a link to it, and gone once another member has
 *   commented (S1-E15-08);
 * - a moderator is told the numbers are for the owner and admins and pointed to the queue, and a
 *   member is refused (architecture 1.8.3); the database refuses both (pgTAP 156);
 * - the page passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Test data: seed personas; the nightly count is run once by hand first.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const adultWriterId = '00000000-0000-4000-8000-000000000001';

/** Opens an address in English as a persona. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  address: string,
): Promise<Page> {
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('staff metrics (S1-E15-02)', () => {
  test.describe.configure({ mode: 'serial' });
  // The nightly job, run now so yesterday's numbers exist (the seed loads after the migration's
  // own 30-day count).
  test.beforeAll(() => {
    runSql('select public.run_daily_metrics();');
  });
  test.afterAll(() => {
    runSql(`update public.profiles set locale = 'ro'
      where handle in ('owner', 'moderator', 'adult_writer');`);
  });

  test('the owner sees the numbers against their targets', async ({ browser }) => {
    const page = await openAs(browser, 'owner', '/staff/metrics');
    await expect(page.getByRole('heading', { name: 'Metrics', exact: true })).toBeVisible();
    await expect(page.getByText(/^Counted on /)).toBeVisible();
    const targets = page.getByRole('region', { name: 'Targets' });
    await expect(targets.getByText('Writers who published')).toBeVisible();
    await expect(targets.getByText('Signed-up readers')).toBeVisible();
    await expect(targets.getByText('Return rate')).toBeVisible();
    await expect(targets.getByText('Approximation')).toBeVisible();
    await expect(targets.getByRole('progressbar')).toHaveCount(3);
    await expect(targets.getByText(/^Target 20 · \d+% of the way$/)).toBeVisible();
    await expect(
      page.getByRole('heading', { name: 'Writers who published, by country' }),
    ).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Members, by country' })).toBeVisible();
    // Totals only: no user ID anywhere on the page (architecture 1.6).
    await expect(page.locator('body')).not.toContainText('00000000-0000-4000-8000');
  });

  test('the owner sees members and works grow, as graphs and as a table', async ({ browser }) => {
    // One real member: the seed's test accounts don't count, so adult_writer loses the mark here.
    runSql(`update auth.users set raw_app_meta_data = raw_app_meta_data - 'seed_persona'
      where id = '${adultWriterId}';`);
    try {
      // Other tests on the same machine may have signed somebody up before, so the expected number
      // comes from the database instead of being fixed at 1.
      const memberCount = runSql('select count(*) from public.counted_members();');
      expect(Number(memberCount)).toBeGreaterThan(0);
      const page = await openAs(browser, 'owner', '/staff/metrics');
      const growth = page.getByRole('region', { name: 'Growth over time' });
      await expect(growth.getByRole('heading', { level: 3 })).toHaveText([
        'Members',
        'Works by members',
        'Classics',
        'Chapter reads',
        'Active members',
        'Writers who published a chapter',
      ]);
      const members = growth.getByRole('region', { name: 'Members', exact: true });
      await expect(members.getByText(new RegExp(`^\\+${memberCount} since `))).toBeVisible();
      // The arrow keys show a point's number and day.
      await members.getByRole('img').press('End');
      await expect(members.locator('b')).toHaveText(memberCount);
      // New ones instead of the total, then another range, then the table.
      await growth.getByRole('radio', { name: 'New', exact: true }).check();
      await growth.getByRole('radio', { name: '30 days' }).check();
      await growth.getByRole('radio', { name: 'Table' }).check();
      await expect(growth.getByRole('columnheader', { name: 'New works' })).toBeVisible();
      await expect(growth.getByRole('img')).toHaveCount(0);
    } finally {
      runSql(`update auth.users set raw_app_meta_data = raw_app_meta_data || '{"seed_persona": true}'
        where id = '${adultWriterId}';`);
    }
  });

  test('the owner sees how regularly members post, week by week', async ({ browser }) => {
    // Two nights a week apart, as the nightly job stores them: 6 of 24, then nobody to answer yet.
    runSql(`insert into public.daily_metrics (metric_date, metric, value)
      select nights.on_day, counts.metric, counts.value
      from (values ((now() at time zone 'Europe/Bucharest')::date - 1),
                   ((now() at time zone 'Europe/Bucharest')::date - 8)) as nights (on_day),
        (values ('regular_posters', 4), ('weekly_posters', 9), ('newcomers', 24),
                ('newcomers_published', 6), ('first_pieces', 3), ('second_pieces', 0),
                ('first_pieces_due', 0), ('first_pieces_answered', 0)) as counts (metric, value)
      on conflict (metric_date, metric, market) do update set value = excluded.value;`);
    try {
      const page = await openAs(browser, 'owner', '/staff/metrics');
      const posting = page.getByRole('region', { name: 'How regularly members post' });
      await expect(posting.getByRole('heading', { level: 3 })).toHaveText([
        'Regular posters',
        'Members who posted this week',
        'New members who publish',
        'Second piece',
        'First pieces answered',
      ]);
      const newcomers = posting.getByRole('region', { name: 'New members who publish' });
      await expect(newcomers.getByText('25%').first()).toBeVisible();
      await expect(newcomers.getByText('6 of 24')).toBeVisible();
      await newcomers.getByRole('img').press('End');
      await expect(newcomers.locator('b')).toHaveText('25%');
      // Nobody of three is 0%; nobody of nobody has no number yet and no graph.
      const secondPiece = posting.getByRole('region', { name: 'Second piece' });
      await expect(secondPiece.getByText('0 of 3')).toBeVisible();
      const answered = posting.getByRole('region', { name: 'First pieces answered' });
      await expect(answered.getByText('No number yet')).toBeVisible();
      await expect(answered.getByRole('img')).toHaveCount(0);
      // The same weeks as a table.
      await posting.getByRole('radio', { name: 'Table' }).check();
      await expect(posting.getByRole('cell', { name: '25% (6 of 24)' })).toHaveCount(2);
      await expect(posting.getByRole('img')).toHaveCount(0);
    } finally {
      runSql(`delete from public.daily_metrics
        where metric_date = (now() at time zone 'Europe/Bucharest')::date - 8;
        select public.run_daily_metrics();`);
    }
  });

  test('a first piece waits on the list until another member comments', async ({ browser }) => {
    // A real member (the seed's test accounts don't count) with one chapter from two days ago.
    const isolated = `(select id from public.profiles where handle = 'teen_17')`;
    runSql(`update auth.users set raw_app_meta_data = raw_app_meta_data - 'seed_persona'
        where id in (${isolated}, '${adultWriterId}');
      insert into public.stories (user_id, slug, title, blurb, category_id, language_code, rating,
        visibility, first_published_at)
      select ${isolated}, 'first-piece-e2e', 'The first lighthouse', 'A blurb.', category_id, 'en',
        'all_ages', 'public', now() - interval '2 days'
      from public.stories where id = '00000000-0000-4000-9000-000000000001';
      insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
        word_count, status, published_title, published_body, published_word_count, first_published_at)
      select id, user_id, 'firste2e', 1, 'Fog', 'x', 1, 'published', 'Fog', 'Text.', 1,
        now() - interval '2 days'
      from public.stories where slug = 'first-piece-e2e';`);
    try {
      const page = await openAs(browser, 'owner', '/staff/metrics');
      const waiting = page.getByRole('region', { name: 'First pieces waiting for a comment' });
      const link = waiting.getByRole('link', { name: 'The first lighthouse · Fog' });
      await expect(link).toHaveAttribute('href', '/s/first-piece-e2e/firste2e');
      await expect(waiting.getByRole('listitem').filter({ hasText: 'Fog' })).toContainText(
        '2 days ago',
      );
      runSql(`insert into public.comments (user_id, chapter_id, body)
        select '${adultWriterId}', id, 'Loved this.' from public.chapters where code = 'firste2e';`);
      await page.reload();
      await expect(waiting.getByText('Every first piece has a comment.')).toBeVisible();
      await expect(link).toHaveCount(0);
    } finally {
      runSql(`delete from public.stories where slug = 'first-piece-e2e';
        update auth.users set raw_app_meta_data = raw_app_meta_data || '{"seed_persona": true}'
        where id in (${isolated}, '${adultWriterId}');`);
    }
  });

  test('a moderator is pointed to the queue and a member is refused', async ({ browser }) => {
    const moderatorPage = await openAs(browser, 'moderator', '/staff/metrics');
    await expect(
      moderatorPage.getByText('These numbers are for the owner and admins.', { exact: false }),
    ).toBeVisible();
    await expect(
      moderatorPage.getByRole('link', { name: 'Open the moderation queue' }),
    ).toHaveAttribute('href', '/staff/moderation');
    await expect(moderatorPage.getByRole('progressbar')).toHaveCount(0);

    const memberPage = await openAs(browser, 'adult_writer', '/staff/metrics');
    await expect(memberPage.getByRole('heading', { name: 'This part is for staff' })).toBeVisible();
    await expect(memberPage.getByRole('progressbar')).toHaveCount(0);
  });

  for (const view of everyView(['/staff/metrics'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'owner';`);
      await useSessionInBrowser(page.context(), (await signInPersona('owner')).session);
      await checkScreen(page, view);
    });
  }
});
