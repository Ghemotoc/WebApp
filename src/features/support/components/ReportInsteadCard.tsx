/**
 * ReportInsteadCard: "To report a story, a comment or something illegal, use Report on it
 * instead" under the support requests (bundle G11c; since NEWLOOK-12b the kit's `.notice` of
 * board J15: an Isabelline box with an "i" and a quiet "Report something" at its end). A support
 * request is not a report: reports go straight to the moderators (S1-E10-02), so this note sends
 * people to the report form.
 * Who shows it: MySupportPage. What it calls: BoxNote, and React Router's Link to /report.
 */
import { Link } from 'react-router';

import { BoxNote } from '@/components/ui/BoxNote';
import { buttonClassName } from '@/components/ui/buttonStyles';

import { useSupportTranslation } from '../registerSupportTranslations';

/**
 * Renders the note.
 *
 * @returns the box with the words and the quiet button
 */
export function ReportInsteadCard() {
  const { t } = useSupportTranslation();
  return (
    <BoxNote
      action={
        <Link to="/report" className={buttonClassName({ variant: 'secondary' })}>
          {t('list.reportLink')}
        </Link>
      }
    >
      {t('list.reportText')}
    </BoxNote>
  );
}
