/**
 * HeaderSearch: the Search button in the website top bar (bundle G4 SHELL; user story 1.7;
 * redrawn in NEWLOOK-2 from boards A01 and A02 of the website new look).
 *
 * Boards A01 to A07 draw one search field only, the Search page's own, so the top bar carries a
 * link to the Search page instead of a second field. A member sees the quiet button with the word
 * "Search" (A01); a visitor, whose bar is fuller, the quiet button with the magnifying glass alone,
 * named "Search" for screen readers (A02). On the Search page itself it shows as the current page.
 * On a narrow screen the tab bar's round Search button takes its place.
 * Who uses it: AppLayout's wide top bar. Where it goes: /search.
 */
import { useTranslation } from 'react-i18next';
import { NavLink } from 'react-router';

import { NavIcon } from '@/components/icons/NavIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';

/** What the button needs. */
export interface HeaderSearchProps {
  /** 'words' for a member's bar (A01), 'icon' for a visitor's (A02). */
  look: 'words' | 'icon';
}

/**
 * Renders the link to the Search page.
 *
 * @param props.look - the word "Search" or the magnifying glass alone
 * @returns the link
 */
export function HeaderSearch({ look }: HeaderSearchProps) {
  const { t } = useTranslation();
  const quietButton = buttonClassName({ variant: 'secondary', size: 'md' });
  if (look === 'words') {
    return (
      <NavLink to="/search" className={`${quietButton} no-underline`}>
        {t('nav.search')}
      </NavLink>
    );
  }
  return (
    <NavLink
      to="/search"
      aria-label={t('nav.search')}
      className={`${quietButton} w-11 px-0 no-underline`}
    >
      <NavIcon name="search" size={18} />
    </NavLink>
  );
}
