/**
 * PictureOpeningsPanel: "Who opened uploaded pictures this week" on the Today page (bundle
 * ADMIN-2, part e2a; Robert's brief of 2 Nov 2026, section 5: every opening of an uploaded
 * picture's original file alerts the owner "by email and in the admin site").
 *
 * Shown only to every owner and the usernames in the setting picture_open_alert_handles; others
 * see nothing. One row per staff member for the last seven days, with a link to the audit log,
 * which names every picture. A folding box, closed by default, at the bottom of Today (S1-E11-44).
 * Who shows it: StaffHomePage. What it calls: usePictureOpenings.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { LabelRows } from '@/components/ui/LabelRows';

import { usePictureOpenings } from '../hooks/usePictureOpenings';
import { dateLocaleFor } from '../../../lib/romania-time';

/**
 * Renders the panel, or nothing for someone who isn't alerted.
 *
 * @returns the panel
 */
export function PictureOpeningsPanel() {
  const { t, i18n } = useTranslation('staff');
  const openings = usePictureOpenings();
  if (openings === null) return null;
  const dateFormat = new Intl.DateTimeFormat(dateLocaleFor(i18n.language), {
    dateStyle: 'medium',
    timeStyle: 'short',
  });
  return (
    <details className="rounded-card border border-border bg-surface p-4">
      <summary className="min-h-11 cursor-pointer content-center type-subheading text-ink-heading">
        {t('home.pictureOpenings.heading')}
      </summary>
      <div className="flex max-w-[720px] flex-col gap-3 pt-4">
        <p className="m-0 type-body text-ink-muted">{t('home.pictureOpenings.intro')}</p>
        {openings.length === 0 ? (
          <p className="m-0 text-ink-muted">{t('home.pictureOpenings.none')}</p>
        ) : (
          <LabelRows
            rows={openings.map((opening) => ({
              label: `@${opening.staffHandle}`,
              value: t('home.pictureOpenings.row', {
                count: opening.openings,
                last: dateFormat.format(new Date(opening.lastOpenedAt)),
              }),
            }))}
          />
        )}
        <Link to="/staff/audit-log" className="self-start text-link underline">
          {t('home.pictureOpenings.auditLog')}
        </Link>
      </div>
    </details>
  );
}
