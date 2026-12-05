/**
 * BugReportPanel: the "Report a bug" panel the tab opens (TRIAL-FEEDBACK; boards J31 and J32).
 *
 * Who uses it: BugReportTab, which loads this file only the first time someone presses the tab.
 * What it calls: Sheet (in the bottom-right corner on computers, 440 px wide, boards J31 and J32
 * of the website new look, NEWLOOK-2; from the bottom on phones), BugReportForm, and
 * hooks/useBugReport.ts.
 * After sending, the panel says thank you beside a green tick, with Close as a quiet button
 * (board J32). Closing a sent report clears
 * the form for the next one; Cancel or Escape keeps what was written, in case it was a slip.
 */
import { useState } from 'react';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { Button } from '@/components/ui/Button';
import { Sheet } from '@/components/ui/Sheet';

import { useBugReport } from '../hooks/useBugReport';
import { useTrialTranslation } from '../registerTrialTranslations';
import { BugReportForm } from './BugReportForm';

/** What the panel needs from the tab. */
export interface BugReportPanelProps {
  isOpen: boolean;
  onClose: () => void;
}

/**
 * The panel.
 *
 * @returns the sheet with the form, or with the thank-you line once sent
 */
export function BugReportPanel({ isOpen, onClose }: BugReportPanelProps) {
  const { t, i18n } = useTrialTranslation();
  const report = useBugReport(i18n.language);
  // A new number gives the next report an empty form.
  const [formNumber, setFormNumber] = useState(0);

  /** Closes the panel; a report that was sent makes way for a fresh form. */
  function close() {
    if (report.isSent) {
      report.reset();
      setFormNumber((number) => number + 1);
    }
    onClose();
  }

  return (
    <Sheet isOpen={isOpen} onClose={close} title={t('bugReport.title')} placement="corner">
      {report.isSent ? (
        // Board J32: a box with the green tick in a circle, the thank-you and what happens next,
        // then Close as a quiet button.
        <div className="flex flex-col items-start gap-4">
          <div
            role="status"
            className="box-surface grid w-full grid-cols-[48px_minmax(0,1fr)] items-start gap-4 rounded-field p-4"
          >
            <span
              aria-hidden="true"
              className="inline-flex size-12 items-center justify-center rounded-full bg-(--success-text) text-(--success-bg)"
            >
              <CheckIcon size={22} />
            </span>
            <div className="flex min-w-0 flex-col gap-1">
              <p className="m-0 type-label font-semibold text-ink-heading">
                {t('bugReport.sentTitle')}
              </p>
              <p className="m-0 type-body text-ink">{t('bugReport.sentBody')}</p>
            </div>
          </div>
          <Button variant="secondary" onClick={close}>
            {t('bugReport.close')}
          </Button>
        </div>
      ) : (
        <BugReportForm
          key={formNumber}
          isSending={report.isSending}
          hasFailed={report.hasFailed}
          onSend={report.send}
          onCancel={onClose}
        />
      )}
    </Sheet>
  );
}
