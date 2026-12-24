/**
 * GuidesHomePage: /<country>/<language>/guides, the Guides home (story GUIDES-2; since NEWLOOK-4d
 * as board A11 of the website new look draws it).
 *
 * Two columns from 1200 px, a 400 px side column at the right:
 * - the main column: the trail "Writers' hub > Writing guides", the page's title in the display
 *   type and its line (the CMS area entry "home"; the title falls back to the interface's "Writing
 *   guides" until staff write one), "Start here" (two big coloured cards staff picked for this
 *   page), "Areas" (one box per area with live guides) and "New this month";
 * - the side column: the learning path "First chapter in 7 days" in a box, for members (its days
 *   and ticks are a member's own; the path opens at /hub/path).
 * An area with no live guide is left out, never shown empty. Nothing but the side box needs an
 * account (GUIDES-2).
 * Who shows it: GuidesRoutes (the router's "guides/*", under the website's place). What it calls:
 * useGuides, GuidesStartHere, GuideAreaCards, GuidesNewThisMonth and the hub's HubPath.
 */
import { useTranslation } from 'react-i18next';

import { SearchTitle } from '@/components/ui/SearchTitle';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useSession } from '@/features/auth/hooks/useSession';
import { HubPath } from '@/features/hub/components/HubPath';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';
import { cn } from '@/lib/utils';

import { useGuides } from '../hooks/useGuides';
import { pickedGuides, type GuideAreaEntry } from '../lib/arrangeGuides';
import { newThisMonth } from '../lib/guidesHome';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideAreaCards } from './GuideAreaCards';
import { GuidesBreadcrumb } from './GuidesBreadcrumb';
import { GuidesNewThisMonth } from './GuidesNewThisMonth';
import { GuidesStartHere } from './GuidesStartHere';

/** How many staff picks "Start here" shows: board A11 draws two cards side by side. */
const startHereMost = 2;

/**
 * The page's header: the trail, the title and the CMS line under it.
 *
 * @param props.home - the CMS "home" entry, when staff wrote one
 * @param props.title - the page's title
 * @returns the header
 */
function GuidesHomeHeader({ home, title }: { home: GuideAreaEntry | undefined; title: string }) {
  return (
    <header {...languageAttributes(home?.languageCode)} className="flex flex-col gap-3">
      <GuidesBreadcrumb steps={[]} isFromHub homeTitle={title} />
      {/* Smaller on phones: "Schreibratgeber" at 48 px is wider than the screen (S1-E18-08). */}
      <h1 className="m-0 type-title text-ink-heading min-[600px]:type-display">{title}</h1>
      {home !== undefined && (
        <p className="m-0 type-lead text-ink">{withBrand(home.content.summary)}</p>
      )}
    </header>
  );
}

/**
 * Renders the page.
 *
 * @returns the Guides home
 */
export function GuidesHomePage() {
  const { t: tCommon } = useTranslation();
  const { t } = useGuidesTranslation();
  const { userId } = useSession();
  const { areas, home, guides, readFailed } = useGuides();
  // Step 1: the page's own words from the CMS, the interface's name until staff write a title.
  const title = withBrand(home?.content.title.trim() || t('guides.title'));
  // Step 2: staff's picks for this page, each area's name for the cards, and this month's guides.
  const picks = pickedGuides(guides, 'guides_home', startHereMost);
  const areaTitles = new Map(areas.map((area) => [area.entryKey, area.content.title]));
  const newGuides = newThisMonth(guides, new Date());
  // Step 3: the side column only for members, so a visitor's page keeps its full width.
  const hasSideColumn = userId !== null;
  return (
    <PageContainer
      className={cn(
        'grid grid-cols-1 gap-12 pt-10 pb-16',
        hasSideColumn && 'min-[1200px]:grid-cols-[minmax(0,1fr)_400px]',
      )}
    >
      {/* SEO-FIX-4: the search title with the words for the guides and the site's name. */}
      <SearchTitle
        title={home?.content.search?.title.trim() || title}
        kind="guides_home"
        language={home?.languageCode}
      />
      <div className="flex min-w-0 flex-col gap-10">
        <GuidesHomeHeader home={home} title={title} />
        {readFailed && <Notice tone="error">{tCommon('website.readFailed')}</Notice>}
        <GuidesStartHere guides={picks} areaTitles={areaTitles} />
        <GuideAreaCards areas={areas} guides={guides} />
        <GuidesNewThisMonth guides={newGuides} areaTitles={areaTitles} />
      </div>
      {/* Step 4: the learning path for members; a visitor has no days to tick yet. */}
      {hasSideColumn && (
        <aside aria-label={t('guides.sideLabel')} className="flex min-w-0 flex-col gap-5">
          <HubPath isSideBox />
        </aside>
      )}
    </PageContainer>
  );
}
