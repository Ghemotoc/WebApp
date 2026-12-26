/** Tests for the page numbers under a story list (S1-E5-35). */
import { render, screen, within } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';

import { PageNumbers } from './PageNumbers';

/** Draws the numbers on one list's address. */
function draw(current: number | null, total: number | null) {
  return render(
    <I18nextProvider i18n={createI18n('en')}>
      <MemoryRouter initialEntries={['/ro/discover/c/poetry?page=2']}>
        <PageNumbers current={current} total={total} />
      </MemoryRouter>
    </I18nextProvider>,
  );
}

describe('the page numbers under a story list', () => {
  it("are links that keep the list's address, with the current page marked", () => {
    draw(2, 100);
    const links = within(screen.getByRole('navigation')).getAllByRole('link');
    expect(links.map((link) => link.getAttribute('href'))).toEqual([
      '/ro/discover/c/poetry',
      '/ro/discover/c/poetry?page=2',
      '/ro/discover/c/poetry?page=3',
      '/ro/discover/c/poetry?page=4',
      '/ro/discover/c/poetry?page=5',
    ]);
    expect(links.map((link) => link.getAttribute('aria-current'))).toEqual([
      null,
      'page',
      null,
      null,
      null,
    ]);
  });

  it.each([
    ['a list of one page', 1, 20],
    ['a list a filter narrows', null, 500],
    ['a list that is still loading', 1, null],
  ])('are not there for %s', (_name, current, total) => {
    draw(current, total);
    expect(screen.queryByRole('navigation')).toBeNull();
  });
});
