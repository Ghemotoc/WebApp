/**
 * ClosedCountryNotice: "Joining from the UK opens soon", shown in place of the sign-up form when
 * the chosen country is one where joining needs an age check that doesn't run yet (DOB-1; board
 * H16b, canvas Version 40 copy; Robert, 10 Dec 2026: UK, Australia and Brazil closed until Didit
 * is live).
 *
 * Board values (kit `.hjcard`, `.hjstate`): the heading, "UK law needs an age check first.
 * Reading stays open.", then a box with a 48 px round info mark, "Nothing typed was kept" and
 * "Joining opens here once the check is ready.", then the quiet "Read classics" button. Every
 * answer was cleared before this shows (useSignUpForm), so the words are true.
 * Who uses it: SignUpCardBody.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonStyles } from '@/components/ui/buttonStyles';

import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** The countries whose own words the locale files hold. */
const countriesWithOwnWords = ['GB', 'AU', 'BR'];

/** What the notice needs. */
interface ClosedCountryNoticeProps {
  /** The chosen country's code. */
  country: string | null;
}

/**
 * Renders the notice.
 *
 * @returns the heading, the line, the state box and the way to keep reading
 */
export function ClosedCountryNotice({ country }: ClosedCountryNoticeProps) {
  const { t } = useAuthTranslation();
  // The UK, Australia or Brazil by name; any other listed country gets the general words.
  const code = country?.toUpperCase() ?? '';
  const words = countriesWithOwnWords.includes(code) ? code : 'other';
  return (
    <div role="alert" className="flex flex-col gap-4">
      <h3 className="m-0 type-title text-ink-heading">
        {t(`signUp.closedCountry.heading.${words}`)}
      </h3>
      <p className="m-0 type-body text-ink">{t(`signUp.closedCountry.lead.${words}`)}</p>
      <div className="grid grid-cols-[48px_minmax(0,1fr)] items-start gap-4 rounded-field border border-border bg-surface p-4">
        <span className="inline-flex size-12 items-center justify-center rounded-full border border-border bg-page text-ink-heading">
          <ActionIcon name="info" size={22} aria-hidden="true" />
        </span>
        <div>
          <p className="m-0 type-long font-semibold text-ink-heading">
            {t('signUp.closedCountry.nothingKept')}
          </p>
          <p className="m-0 mt-1 type-body text-ink">{t('signUp.closedCountry.opensLater')}</p>
        </div>
      </div>
      <Link to="/classics" className={`${buttonStyles({ variant: 'secondary' })} self-start`}>
        {t('signUp.closedCountry.readClassics')}
      </Link>
    </div>
  );
}
