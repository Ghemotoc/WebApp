/**
 * SchoolSignsFirst: how a teacher gets the badge while no form is open: the school signs an
 * agreement first (story S1-E2-34; Robert, 28 Dec 2026, card: "No, contract first").
 *
 * Who shows it: TeacherBadgePanel, to an adult who may ask and has no badge, in place of
 * TeacherBadgeForm. Where it goes: Contact us (/contact), where a teacher or a school writes to us.
 */
import { Link } from 'react-router';

import { useTeacherBadgeTranslation } from '../registerTeacherBadgeTranslations';

/**
 * Renders the sentence and its link.
 *
 * @returns the text with a link to Contact us
 */
export function SchoolSignsFirst() {
  const { t } = useTeacherBadgeTranslation();
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 type-body text-ink">{t('settings.schoolSignsFirst')}</p>
      <Link
        to="/contact"
        className="inline-flex min-h-11 items-center self-start type-body font-semibold text-link underline"
      >
        {t('settings.writeToUs')}
      </Link>
    </div>
  );
}
