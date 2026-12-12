/**
 * StaffSignInBar: the slim staff top bar on the staff sign-in page (board S13-StaffSignIn,
 * NEWLOOK-14).
 *
 * Who uses it: StaffSignInPage.
 * What it calls: StaffBarBrand (the logo and the Staff tag) and the staff locale.
 * It is the staff bar of S01 with nothing a signed-out person can use: no find field, no menu, no
 * name and no Sign out. On the right, "Not staff?" and a link to the member log-in, because a
 * member who lands here by mistake needs the way out (S13).
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { StaffBarBrand } from '@/app/shell/StaffBarBrand';

/** Where members log in (the member log-in page, board H05). */
const memberLogInPath = '/sign-in';

/**
 * Renders the bar.
 *
 * @returns the header with the brand and the member log-in link
 */
export function StaffSignInBar() {
  const { t } = useTranslation('staff');
  return (
    // The same matte lilac bar as S01, 72 px under the 4 px Staff strip, with no blur (no glass in
    // the new look). It wraps on narrow screens so nothing scrolls sideways (CLAUDE.md rule 21).
    <header className="border-t-4 border-b border-t-(--staff-strip) border-b-(--panel-border) bg-(image:--nav-bar-bg) pt-[env(safe-area-inset-top)]">
      <div className="flex min-h-18 flex-wrap items-center gap-x-5 gap-y-2 px-6 py-2">
        <StaffBarBrand />
        <div className="ml-auto flex flex-wrap items-center gap-4">
          <span className="type-meta text-ink-muted">{t('signIn.notStaff')}</span>
          <Link
            to={memberLogInPath}
            className="inline-flex min-h-11 items-center font-semibold text-link underline"
          >
            {t('signIn.memberLogIn')}
          </Link>
        </div>
      </div>
    </header>
  );
}
