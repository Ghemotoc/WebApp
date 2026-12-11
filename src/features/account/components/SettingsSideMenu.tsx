/**
 * SettingsSideMenu: Settings' side column on a page that belongs to a Settings group but has an
 * address of its own (NEWLOOK-12b, boards J15, J20 and J21: the support pages under Account):
 * the "Settings" title and the menu with that group marked open.
 *
 * Signed out, only the title shows: the menu's groups would all ask to log in.
 * Who uses it: SupportFrame (features/support). What it calls: useSession and SettingsNav.
 */
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';

import type { SettingsGroupKey } from '../lib/settingsGroups';

import { SettingsNav } from './SettingsNav';

/**
 * Renders the side column's parts.
 *
 * @param props.open - the group the page belongs to
 * @returns the title and, when signed in, the menu
 */
export function SettingsSideMenu({ open }: { open: SettingsGroupKey }) {
  const { t } = useTranslation('account');
  const session = useSession();
  const isSignedIn = session.isKnown && session.userId !== null;
  return (
    <>
      <h1 className="m-0 type-title text-ink-heading break-words">{t('settings.heading')}</h1>
      {isSignedIn && <SettingsNav open={open} />}
    </>
  );
}
