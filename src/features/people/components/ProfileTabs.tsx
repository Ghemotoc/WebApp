/**
 * ProfileTabs: Overview, "Stories 7" and "Lists and bookshelves" under a profile's band (boards
 * C04 to C06, kit `.tabs`; NEWLOOK-6). Each is a link to its own address, so it can be shared and
 * Back works; the current one is marked aria-current="page" and drawn in the selected fill.
 * Who uses it: WriterProfilePage, ProfileStoriesPage and ProfileBookshelvesPage. What it calls:
 * React Router's Link.
 */
import { Link } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';

import { usePeopleTranslation } from '../registerPeopleTranslations';

/** Which page of the profile is open. */
export type ProfileTab = 'overview' | 'stories' | 'lists';

/** One tab: 40 px, the control edge; the current one in the selected Revolver fill. */
const tabClasses =
  'inline-flex h-10 items-center rounded-field border px-4 type-label no-underline';
const currentClasses = 'border-chip-on bg-chip-on font-semibold text-chip-on-text';
const otherClasses = 'border-control-border bg-paper text-ink-heading hover:bg-tint';

/**
 * Renders the tabs.
 *
 * @param props.handle - the profile's username
 * @param props.storyCount - how many stories the person has published, for "Stories 7"
 * @param props.current - the page that is open
 * @returns the navigation
 */
export function ProfileTabs(props: { handle: string; storyCount: number; current: ProfileTab }) {
  const { t, i18n } = usePeopleTranslation();
  const base = `/u/${encodeURIComponent(props.handle)}`;
  const tabs: { tab: ProfileTab; to: string; label: string }[] = [
    { tab: 'overview', to: base, label: t('tabs.overview') },
    {
      tab: 'stories',
      to: `${base}/stories`,
      label: t('tabs.stories', {
        shown: new Intl.NumberFormat(i18n.language).format(props.storyCount),
      }),
    },
    { tab: 'lists', to: `${base}/bookshelves`, label: t('tabs.lists') },
  ];
  return (
    <PageContainer className="pt-6">
      <nav aria-label={t('tabs.label')}>
        <ul className="m-0 flex list-none flex-wrap gap-2 p-0">
          {tabs.map(({ tab, to, label }) => {
            const isCurrent = tab === props.current;
            return (
              <li key={tab}>
                <Link
                  to={to}
                  aria-current={isCurrent ? 'page' : undefined}
                  className={`${tabClasses} ${isCurrent ? currentClasses : otherClasses}`}
                >
                  {label}
                </Link>
              </li>
            );
          })}
        </ul>
      </nav>
    </PageContainer>
  );
}
