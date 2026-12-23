/**
 * PoliceReportTick: "This is the police report" on the form that logs a referral (story S1-E10-18,
 * REPORT-1; Nora, SAFETY, 23 Dec 2026).
 *
 * Only a referral with this tick lets the notice to the uploader of a suspected abuse image leave
 * and takes the case off Today, so a helpline can be logged at any time without telling them.
 * Who shows it: ReferralLog. What it calls: the onChange() it is given.
 */
import { useTranslation } from 'react-i18next';

/** What the tick needs. */
interface PoliceReportTickProps {
  isTicked: boolean;
  onChange: (isTicked: boolean) => void;
}

/**
 * Renders the tick with its label.
 *
 * @param props - whether it is ticked, and who to tell when that changes
 * @returns the labelled checkbox
 */
export function PoliceReportTick({ isTicked, onChange }: PoliceReportTickProps) {
  const { t } = useTranslation('moderation');
  return (
    <label className="flex min-h-11 items-center gap-2 type-body text-ink">
      <input
        type="checkbox"
        className="size-5"
        checked={isTicked}
        onChange={(event) => onChange(event.target.checked)}
      />
      {t('safeguarding.policeReport')}
    </label>
  );
}
