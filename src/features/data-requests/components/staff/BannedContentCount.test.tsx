/**
 * Unit tests for the count of banned accounts past their twelve months (S1-E13-12): what staff see while
 * the nightly job only counts, and that nothing shows otherwise.
 */
import { render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import { BannedContentCount } from './BannedContentCount';

const answer = vi.hoisted(() => ({ value: { count: null as unknown, loadFailed: false } }));
vi.mock('../../hooks/useBannedContentCount', () => ({
  useBannedContentCount: () => answer.value,
}));

/** The section, in English. */
function panel() {
  return (
    <I18nextProvider i18n={createI18n('en')}>
      <BannedContentCount />
    </I18nextProvider>
  );
}

const count = { months: 12, noticeDays: 30, over: 3, soon: 1, nextOn: '2028-01-05' };

describe('BannedContentCount', () => {
  it('says how many accounts are past the limit, how many come soon, and that nothing is deleted', () => {
    answer.value = { count, loadFailed: false };
    render(panel());
    const section = screen.getByRole('region', { name: 'Banned accounts past 12 months' });
    expect(section).toHaveTextContent('nothing is deleted');
    expect(section).toHaveTextContent('Past 12 months3');
    expect(section).toHaveTextContent('In the next 30 days1');
    expect(section).toHaveTextContent('5 January 2028');
  });

  it('says so when there is no next date', () => {
    answer.value = { count: { ...count, over: 0, soon: 0, nextOn: null }, loadFailed: false };
    render(panel());
    expect(screen.getByText('None')).toBeVisible();
  });

  it('draws nothing while there is nothing to count, and an error when the count fails', () => {
    answer.value = { count: null, loadFailed: false };
    const { container, rerender } = render(panel());
    expect(container).toBeEmptyDOMElement();
    answer.value = { count: null, loadFailed: true };
    rerender(panel());
    expect(screen.getByRole('alert')).toHaveTextContent('Couldn’t load the count');
  });
});
