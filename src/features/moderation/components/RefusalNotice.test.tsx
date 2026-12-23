/**
 * Tests for the refusal that points at "Reverse the decision" (story S1-E10-29): the link is there only
 * when the database named the case, which it does for safeguarding staff alone.
 */
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import english from '../../../locales/en/moderation.json';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { RefusalNotice, type RefusalNoticeProps } from './RefusalNotice';

/** Draws the notice in English. */
function showNotice(props: RefusalNoticeProps) {
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  return render(
    <MemoryRouter>
      <AppProviders i18n={i18n}>
        <RefusalNotice {...props} />
      </AppProviders>
    </MemoryRouter>,
  );
}

describe('a refused change to such a decision', () => {
  it('links safeguarding staff to the case', () => {
    showNotice({ failure: 'reversal_needed', caseId: 'c1' });
    expect(screen.getByRole('link', { name: english.reversal.open })).toHaveAttribute(
      'href',
      '/staff/moderation/cases/c1#reverse-decision',
    );
  });

  it('tells other staff only that someone else decides', () => {
    showNotice({ failure: 'handled_by_other', caseId: null });
    expect(screen.getByRole('alert')).toHaveTextContent(english.failures.handled_by_other);
    expect(screen.queryByRole('link')).not.toBeInTheDocument();
  });
});
