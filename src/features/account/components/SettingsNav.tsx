/**
 * SettingsNav: Settings' side menu, one link per group (bundle PROFILE-1, 6 Nov 2026; the menu
 * of design/boards/Settings.dc.html, "Settings sections").
 *
 * Each item is a real link to the group's address (/settings#privacy), so it works with the
 * keyboard, opens in a new tab and keeps Back working; the open group is marked aria-current.
 * Every item is 44 px tall (CLAUDE.md rule 9: 24 px minimum targets). Under 1024 px the menu sits
 * above the open group; from 1024 px it sits in SettingsColumns' side column, which stays in view.
 * Since NEWLOOK-12a it is the new look's settings menu (kit `.setnav`, boards J01 to J34): seven
 * groups, the open one on the selected fill (Revolver by day, violet at night) in semibold, so it
 * shows by fill and weight, not colour alone (WCAG 1.4.1).
 * The person's reports and certificates have their own pages, so the menu also links to them
 * ("Reports sent" and "Certificates") under a fine line; the boards leave them out
 * (docs/board-fixes.md).
 * Who shows it: SettingsPage, and SettingsSideMenu on the support pages (NEWLOOK-12b, boards J15,
 * J20 and J21). What it calls: React Router's Link.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { settingsGroupKeys, type SettingsGroupKey } from '../lib/settingsGroups';

/** The look of the two links to pages outside Settings. */
const pageLinkClassName =
  'flex min-h-11 items-center rounded-field px-4 type-label font-normal text-ink-muted no-underline hover:bg-tint';

/** What the menu needs. */
export interface SettingsNavProps {
  open: SettingsGroupKey;
  /** Called when a person picks a group, so the page can move the focus to it; left out on a
   * page outside Settings, where the link simply opens the group. */
  onPick?: () => void;
}

/**
 * One group's link: the open one on the selected fill (kit `.setnav a[aria-current]`), the others
 * in ink with a soft tint on hover.
 *
 * @returns the link
 */
function SettingsNavItem({
  groupKey,
  isOpen,
  onPick,
}: {
  groupKey: SettingsGroupKey;
  isOpen: boolean;
  onPick?: () => void;
}) {
  const { t } = useTranslation('account');
  // The open group gets the selected fill and weight; the others tint softly on hover.
  const look = isOpen
    ? 'bg-chip-on font-semibold text-chip-on-text'
    : 'font-normal text-ink hover:bg-tint';
  return (
    <Link
      // The full address, so the menu also works on a page outside Settings (/support).
      to={{ pathname: '/settings', hash: groupKey }}
      aria-current={isOpen ? 'true' : undefined}
      onClick={onPick}
      className={`flex min-h-11 items-center rounded-field px-4 type-label no-underline ${look}`}
    >
      {t(`settings.groups.${groupKey}`)}
    </Link>
  );
}

/**
 * Renders the menu.
 *
 * @returns the nav
 */
export function SettingsNav({ open, onPick }: SettingsNavProps) {
  const { t } = useTranslation('account');
  return (
    <nav
      aria-label={t('settings.groupsLabel')}
      // Unboxed, as on the boards: the links sit straight on the page.
      className="flex min-w-0 flex-col gap-1"
    >
      {settingsGroupKeys.map((key) => (
        <SettingsNavItem key={key} groupKey={key} isOpen={key === open} onPick={onPick} />
      ))}
      {/* Reports, appeals and certificates live on pages of their own (the board's last two),
          under a fine line and in lighter text. */}
      <hr className="my-3 border-0 border-t border-hairline" />
      <Link to="/my-reports" className={pageLinkClassName}>
        {t('settings.myReportsLink')}
      </Link>
      <Link to="/certificates" className={pageLinkClassName}>
        {t('settings.certificatesLink')}
      </Link>
    </nav>
  );
}
