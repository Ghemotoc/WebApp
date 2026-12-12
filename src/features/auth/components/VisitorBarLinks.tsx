/**
 * VisitorBarLinks: "Log in" and "Join free" at the end of the website top bar for a visitor
 * (bundle NEWLOOK-2, board A02 of the website new look; approved by Robert, 4 Dec 2026).
 *
 * Both are quiet buttons, so the page's own main button (the hero's raspberry "Join free") stays
 * the one main action on screen (one main button a view, CLAUDE.md, Designs). On a narrow screen
 * the phone header keeps the one "Get in" button (GETIN-1, AccountLinks).
 * Who uses it: AppLayout's wide top bar, signed out. Where it goes: /sign-in and /sign-up.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';

/**
 * Renders the two links.
 *
 * @returns Log in, then Join free
 */
export function VisitorBarLinks() {
  const { t } = useTranslation();
  const quietButton = `${buttonClassName({ variant: 'secondary', size: 'md' })} whitespace-nowrap no-underline`;
  return (
    <>
      <Link to="/sign-in" className={quietButton}>
        {t('nav.logIn')}
      </Link>
      <Link to="/sign-up" className={quietButton}>
        {t('nav.joinFree')}
      </Link>
    </>
  );
}
