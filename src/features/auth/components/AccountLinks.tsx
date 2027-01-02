/**
 * AccountLinks: the top bar's account links (story S1-E2-01; S1-E2-05 adds "Log in" and the
 * account button).
 *
 * Signed out, in the phone header, it shows one "Log in" button: the boards' words (Robert, 12 Dec
 * 2026, AUDIT-2, replacing the "Get in" of GETIN-1), and one button so the narrow header has room.
 * The log-in page's "New here? Join for free" line under the form leads to sign-up; the wide top
 * bar shows Log in and Join free (VisitorBarLinks). Signed in, it shows AccountMenu (the public
 * profile, Edit profile, Settings, Log out; NAV-1) with the first letter of the person's pen name
 * or username.
 * Who uses it: AppLayout, in the top bar's end slot, after the language drop-down.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { useMyNames } from '@/features/account/hooks/useMyNames';
import { displayName } from '@/features/account/lib/nameRules';
import { firstLetterOf } from '@/lib/first-letter';

import { useSession } from '../hooks/useSession';

import { AccountMenu } from './AccountMenu';

/**
 * The name, username and letter the account button and its panel show.
 *
 * @returns the shown name and username (null before a username is chosen) and the first letter
 *   of the name, or "?" before then
 */
function useAccountNames() {
  const { names } = useMyNames();
  const name = names === null ? null : displayName(names.handle, names.penName);
  const handle =
    names === null || names.handle === null || names.handle === '' ? null : names.handle;
  const initial = name === null ? '?' : firstLetterOf(name) || '?';
  return { name, handle, initial };
}

/**
 * Renders the links for the person's state.
 *
 * @returns the "Log in" button when signed out; the account button when signed in;
 *   nothing while unknown
 */
export function AccountLinks() {
  const { t } = useTranslation();
  const { userId, isKnown } = useSession();
  const { name, handle, initial } = useAccountNames();
  if (!isKnown) return null;
  if (userId !== null) return <AccountMenu initial={initial} name={name} handle={handle} />;
  // One way in on a narrow screen: log-in first, with sign-up one line below its form.
  return (
    <Link
      to="/sign-in"
      className="inline-flex h-11 items-center rounded-field button-main px-4 type-body font-semibold whitespace-nowrap no-underline"
    >
      {t('nav.logIn')}
    </Link>
  );
}
