/**
 * Tests for one report a member sent, on "Reports and decisions" (S1-E10-42).
 *
 * Who runs it: Vitest. What it checks: the line that says how to disagree stands only under a
 * decided report, names its reference and leads to Contact us.
 */
import { render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { MyReport } from '../api/statements';

import { MyReportRow } from './MyReportRow';

/** A report a moderator decided: nothing was wrong with the text. */
const decidedReport: MyReport = {
  reference: 'R-TEST-42',
  reason: 'insults',
  itemType: 'comment',
  itemSummary: 'A comment about the ending',
  sentAt: '2027-01-02T10:00:00Z',
  isDecided: true,
  outcome: 'no_action',
  decidedAt: '2027-01-03T10:00:00Z',
};

/** Draws one report in a list, as the page does. */
function renderReport(report: MyReport) {
  render(
    <I18nextProvider i18n={createI18n('en')}>
      <MemoryRouter>
        <ul>
          <MyReportRow report={report} />
        </ul>
      </MemoryRouter>
    </I18nextProvider>,
  );
}

describe('a report on "Reports and decisions"', () => {
  it('says under a decided report how to disagree, until when and with which reference', () => {
    renderReport(decidedReport);

    expect(screen.getByText(/^Disagree/)).toHaveTextContent(
      'Disagree? Write to the moderators within six months and name R-TEST-42.',
    );
    expect(screen.getByRole('link', { name: 'Write to the moderators' })).toHaveAttribute(
      'href',
      '/contact',
    );
  });

  it('says nothing about disagreeing while the report waits', () => {
    renderReport({ ...decidedReport, isDecided: false, outcome: null, decidedAt: null });

    expect(screen.queryByRole('link')).not.toBeInTheDocument();
  });
});
