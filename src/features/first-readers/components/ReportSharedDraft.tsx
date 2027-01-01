/**
 * ReportSharedDraft: "Report" for a chapter someone shared before it is published (story
 * S1-E3-24). A report closes the chapter between the two people, so the screen asks the database
 * again once the dialog closes.
 *
 * Who shows it: FirstReadingBar, ReportOrBlock and the Inbox's request (InboxFirstReaderRequest).
 * What it calls: ReportButton.
 */
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import type { FirstReadingPerson } from '../api/firstReading';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

/**
 * Renders the button.
 *
 * @param props.copyId - the copy to report
 * @param props.onClosed - called when the dialog closes, sent or not
 * @returns the quiet 44 px button
 */
export function ReportSharedDraft(props: {
  writer: FirstReadingPerson;
  copyId: string;
  unit: ChapterUnit;
  onClosed: () => void;
}) {
  const { t } = useFirstReadingTranslation();
  return (
    <ReportButton
      look="quiet"
      itemType="shared_draft"
      itemReference={props.copyId}
      itemLabel={t('reading.reportLabel', {
        name: props.writer.displayName,
        ...unitContext(props.unit),
      })}
      onClosed={props.onClosed}
    />
  );
}
