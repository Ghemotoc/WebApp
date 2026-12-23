/**
 * Tests for the blocks S1-E11-96 added to the product pages: the class with its assignment, the
 * class points, the certificate to try and the closing band's own button.
 * Calls: LandingPageView through renderWithProviders, so the lazy chunks load as for a visitor.
 */
import { configure, fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from '../LandingPageView';

// The blocks load as separate files; on a busy machine that takes longer than the usual second.
configure({ asyncUtilTimeout: 5000 });

/** One block with the same words in both languages. */
function block(kind: LandingBlock['kind'], words: Record<string, string>, shared = {}) {
  return { id: `classes-${kind}`, kind, ...shared, en: words, ro: words } satisfies LandingBlock;
}

/** The page's blocks, shortened. */
const blocks: LandingBlock[] = [
  block(
    'hero',
    { title: 'For schools', button_label: 'Start a class space' },
    { showcase: 'tool', tint: 'green', link: '/contact', button_direct: true },
  ),
  block('class_room', {
    heading: 'Creative writing',
    room_meta: '24 students',
    task_title: 'A ghost story',
    task_due: 'Due Friday',
    task_reminder: 'Reminder on Thursday',
    student_lines: 'Wren Moss | Handed in\nTeo Vale | Draft',
  }),
  block('class_points', {
    heading: 'Class points',
    body: 'Ten a week.',
    point_lines: 'House | Wren Moss | 2\nGhost | Teo Vale | 3\nHomework | Ink | 3\nMoon | Ada | 1',
  }),
  block('try_certificate', {
    heading: 'Certificates',
    body: 'Pick a color.',
    person_name: 'Wren Moss',
    programme_name: 'the Ghost Story Contest',
    class_name: 'Creative writing',
    teacher_name: 'Ms. Ionescu',
  }),
  block('closing', { heading: 'Start', button_label: 'Write to us' }, { link: '/contact' }),
];

/** Draws the page as a visitor sees it. */
function drawPage() {
  return renderWithProviders(
    <MemoryRouter>
      <LandingPageView
        content={{ theme: 'plum', blocks }}
        language="en"
        hasEnded={false}
        pageType="information"
        extras={{ pictures: {}, featured: null, reminder: null }}
      />
    </MemoryRouter>,
    'en',
  );
}

describe('the Classes page', () => {
  // The choices stay in the tab, so each test starts from the page's own words.
  beforeEach(() => sessionStorage.clear());

  it('shows the class with its assignment and what each student did', async () => {
    drawPage();
    const room = within(await screen.findByRole('region', { name: 'Creative writing' }));
    expect(room.getByRole('heading', { name: 'A ghost story' })).toBeVisible();
    expect(room.getAllByRole('listitem')).toHaveLength(2);
    expect(room.getByText('Handed in')).toBeVisible();
  });

  it('gives at most 3 points to a chapter and at most 10 a week', async () => {
    drawPage();
    const points = within(await screen.findByRole('region', { name: 'Class points' }));
    // 9 of the 10 points are given: one is left, and a chapter with 3 takes no more.
    expect(points.getByText('1', { selector: 'p span' })).toBeVisible();
    const more = points.getAllByRole('button', { name: /^More points for/ });
    const [first, second] = more as [HTMLElement, HTMLElement];
    expect(second).toHaveAttribute('aria-disabled', 'true');
    // The last point goes to the first chapter; then every "more" button is off.
    fireEvent.click(first);
    expect(points.getByText('0', { selector: 'p span' })).toBeVisible();
    for (const button of more) expect(button).toHaveAttribute('aria-disabled', 'true');
    fireEvent.click(second);
    expect(points.getAllByRole('status').map((shown) => shown.textContent)).toEqual([
      '3',
      '3',
      '3',
      '1',
    ]);
  });

  it('changes the certificate with the name, the result and the seal', async () => {
    drawPage();
    const band = within(await screen.findByRole('region', { name: 'Certificates' }));
    const sheet = within(await band.findByRole('article'));
    fireEvent.change(band.getByLabelText('Name on the certificate'), {
      target: { value: 'Ada Fir' },
    });
    expect(sheet.getByText('Ada Fir')).toBeVisible();
    expect(sheet.getByText(/won/)).toBeVisible();
    fireEvent.click(band.getByRole('radio', { name: 'Finalist' }));
    expect(sheet.queryByText(/won/)).toBeNull();
    fireEvent.click(band.getByRole('radio', { name: 'School crest' }));
    expect(band.getByRole('article').querySelector('img')).toHaveAttribute(
      'src',
      '/landing/school-crest.svg',
    );
    // The sample's code belongs to no certificate, so nothing links to the check.
    expect(sheet.queryByRole('link')).toBeNull();
  });

  it('draws the closing band with its own button', async () => {
    drawPage();
    expect(await screen.findByRole('link', { name: 'Write to us' })).toHaveAttribute(
      'href',
      '/contact',
    );
  });
});
