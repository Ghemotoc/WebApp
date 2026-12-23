/**
 * Tests for what the page says once "Sexual image of a minor" is done (story S1-E10-18, REPORT-1;
 * Nora, SAFETY, 23 Dec 2026): it never says a staff account is closed while it is still open.
 */
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';
import type { AbuseImageOutcome } from '@/schemas/abuseImage';

import english from '../../../locales/en/moderation.json';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { AbuseImageDoneNotice } from './AbuseImageDoneNotice';

/** Draws the notice in English; the staff texts arrive with their pages, so the test adds them. */
function showNotice(outcome: AbuseImageOutcome | null) {
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  render(
    <AppProviders i18n={i18n}>
      <AbuseImageDoneNotice outcome={outcome} />
    </AppProviders>,
  );
}

describe('the notice after "Sexual image of a minor"', () => {
  it('says the account is closed for a member', () => {
    showNotice({ accountClosed: true, uploaderIsStaff: false });
    expect(screen.getByRole('status')).toHaveTextContent(english.abuseStep.done);
  });

  it('says a staff account is still open', () => {
    showNotice({ accountClosed: false, uploaderIsStaff: true });
    expect(screen.getByRole('status')).toHaveTextContent(english.abuseStep.doneStaff);
    expect(screen.queryByText(english.abuseStep.done)).not.toBeInTheDocument();
  });

  it('shows nothing before the step is done', () => {
    showNotice(null);
    expect(screen.queryByRole('status')).not.toBeInTheDocument();
  });
});
