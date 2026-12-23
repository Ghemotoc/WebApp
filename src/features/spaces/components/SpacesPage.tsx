/**
 * SpacesPage: the spaces a member can see, at /spaces (bundle FORUMS-2, part a; S1-E8-06; redrawn
 * as board F06 in bundle BOOKS-7, user story 7.6).
 *
 * As the board draws it (NEWLOOK-9b, board F06): the breadcrumb "Together › Spaces", the display
 * title, the lead line and "Create a space" (the raspberry main button) under it; then "Joined",
 * the spaces the member is in (class spaces included, only for their members), then "More spaces"
 * with its order segments,
 * Join or Ask to join on each row and "Show 20 more"; then one advert banner after the lists
 * (slot spaces_wide; never on a class space, which this page isn't), and "How spaces work" in the
 * side column. A student with a class code finds "Join a class" beside "Create a space" (bundle
 * CLASSES, part b).
 * Who shows it: the router; "See all spaces" on Together and a space's breadcrumb link here.
 * Anyone can read it; the database leaves out the spaces the reader may not see.
 * What it calls: SpacesJoinedSection and SpacesMoreSection (space_list()), PageAdSlot.
 */
import { Link } from 'react-router';

import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { PageContainer } from '@/components/ui/PageContainer';
import { SearchTitle } from '@/components/ui/SearchTitle';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';

import { useSpacesTranslation } from '../registerSpacesTranslations';

import { SpacesJoinedSection } from './SpacesJoinedSection';
import { SpacesMoreSection } from './SpacesMoreSection';

/**
 * The breadcrumb, the title, the lead line and the two ways in.
 *
 * @returns the page's header
 */
function SpacesHeader() {
  const { t } = useSpacesTranslation();
  const steps = [{ label: t('space.forums'), to: '/forums' }, { label: t('title') }];
  return (
    <header className="flex flex-col gap-3">
      <Breadcrumb label={t('space.breadcrumb')} steps={steps} />
      <h1 className="m-0 type-display">{t('title')}</h1>
      <p className="m-0 type-lead">{t('intro')}</p>
      <div className="mt-1 flex flex-wrap items-center gap-4">
        <Link to="/spaces/new" className={buttonClassName()}>
          {t('create')}
        </Link>
        {/* A student with a class code types it on /class (bundle CLASSES, part b). */}
        <Link
          to="/class"
          className="hit-target inline-flex min-h-6 items-center type-body text-link underline"
        >
          {t('joinClassLink')}
        </Link>
      </div>
    </header>
  );
}

/** The three rules of the side box, in the board's order. */
const howKeys = ['how.join', 'how.ages', 'how.classes'] as const;

/**
 * "How spaces work" (board F06): the outlined box of the side column with three rules.
 *
 * @returns the box
 */
function HowSpacesWork() {
  const { t } = useSpacesTranslation();
  return (
    <aside
      aria-labelledby="spaces-how"
      className="flex flex-col gap-3 rounded-card border border-hairline p-6"
    >
      <h2 id="spaces-how" className="m-0 type-subheading">
        {t('how.title')}
      </h2>
      <ul className="m-0 flex list-disc flex-col gap-2 pl-5 type-body">
        {howKeys.map((key) => (
          <li key={key}>{t(key)}</li>
        ))}
      </ul>
    </aside>
  );
}

/**
 * Renders the page.
 *
 * @returns the header, the two lists and the advert
 */
export function SpacesPage() {
  const { t } = useSpacesTranslation();
  return (
    <PageContainer className="pt-10 pb-12">
      {/* "Spaces · Book clubs and writing groups" and the site's name (S1-E11-58). */}
      <SearchTitle title={t('title')} kind="spaces" />
      {/* Board F06 (NEWLOOK-9b): the lists in the main column, "How spaces work" in the 400 px
          side column from 1200 px; below that it follows the lists. */}
      <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <div className="flex min-w-0 flex-col gap-10">
          <SpacesHeader />
          <SpacesJoinedSection />
          <SpacesMoreSection />
          {/* One banner after the lists (user story 7.6), 728 × 90, as the board draws it. */}
          <PageAdSlot pageKey="spaces" position={1} />
        </div>
        <HowSpacesWork />
      </div>
    </PageContainer>
  );
}
