/**
 * ReportOrBlock: Report and Block under a request, under the shared chapter and after it closed
 * (story S1-E3-24; Nora, SAFETY, 28 Dec 2026: both must be easy to find, before Read and once it
 * ended too).
 *
 * Who shows it: FirstReadingPage, SharedChapterReading and ClosedReading. What it calls:
 * ReportSharedDraft and ChatBlockDialog.
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { ChatBlockDialog } from '@/features/messages/components/ChatBlockDialog';
import { useMessagesTranslation } from '@/features/messages/registerMessagesTranslations';
import type { ChapterUnit } from '@/lib/chapter-kinds';

import type { FirstReadingPerson } from '../api/firstReading';

import { ReportSharedDraft } from './ReportSharedDraft';

/**
 * Renders the two buttons.
 *
 * @param props.copyId - the copy to report, or null when it can't be reported any more
 * @param props.onReportClosed - called when the report dialog closes, sent or not
 * @returns the row
 */
export function ReportOrBlock(props: {
  writer: FirstReadingPerson;
  copyId: string | null;
  unit: ChapterUnit;
  onReportClosed: () => void;
}) {
  const messages = useMessagesTranslation();
  const [isBlockOpen, setIsBlockOpen] = useState(false);
  const name = props.writer.displayName;
  return (
    <div className="flex flex-wrap items-center gap-3">
      {props.copyId !== null && (
        <ReportSharedDraft
          writer={props.writer}
          copyId={props.copyId}
          unit={props.unit}
          onClosed={props.onReportClosed}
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
