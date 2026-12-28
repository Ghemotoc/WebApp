/**
 * ReportOrBlock: Report and Block under a shared chapter, while it is open and after it closed
 * (story S1-E3-24; Nora, SAFETY, 28 Dec 2026: both must be easy to find, also once it ended).
 *
 * Who shows it: SharedChapterReading and ClosedReading. What it calls: ReportButton and
 * ChatBlockDialog.
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { ChatBlockDialog } from '@/features/messages/components/ChatBlockDialog';
import { useMessagesTranslation } from '@/features/messages/registerMessagesTranslations';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import type { FirstReadingPerson } from '../api/firstReading';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

/**
 * Renders the two buttons.
 *
 * @param props.copyId - the copy to report, or null when it can't be reported any more
 * @returns the row
 */
export function ReportOrBlock(props: {
  writer: FirstReadingPerson;
  copyId: string | null;
  unit: ChapterUnit;
}) {
  const { t } = useFirstReadingTranslation();
  const messages = useMessagesTranslation();
  const [isBlockOpen, setIsBlockOpen] = useState(false);
  const name = props.writer.displayName;
  return (
    <div className="flex flex-wrap items-center gap-3">
      {props.copyId !== null && (
        <ReportButton
          look="quiet"
          itemType="shared_draft"
          itemReference={props.copyId}
          itemLabel={t('reading.reportLabel', { name, ...unitContext(props.unit) })}
        />
      )}
      <Button
        variant="secondary"
        aria-haspopup="dialog"
        aria-label={messages.t('block.open', { name })}
        onClick={() => setIsBlockOpen(true)}
      >
        {messages.t('block.button')}
      </Button>
      <ChatBlockDialog
        isOpen={isBlockOpen}
        onClose={() => setIsBlockOpen(false)}
        handle={props.writer.handle}
        name={name}
        afterBlockTo="/inbox"
      />
    </div>
  );
}
