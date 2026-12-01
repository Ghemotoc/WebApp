/**
 * GuidesHomePage: /<country>/<language>/guides, the Guides home (story GUIDES-2; board A11).
 *
 * From the top: the page's title and line (the CMS area entry "home"; the title falls back to the
 * interface's "Writing guides" until staff write one), "Start here" with up to three guides staff
 * picked for this page, then one section per area: its name, its line, a link to the area's page
 * naming how many guides it holds, and its first four guides as cards. An area with no live guide
 * is left out, never shown empty. Nothing here needs an account (GUIDES-2).
 * Who shows it: GuidesRoutes (the router's "guides/*", under the website's place). What it calls: useGuides, GuideCardGrid.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import { useGuides } from '../hooks/useGuides';
import type { GuideAreaEntry, GuideEntry } from '../lib/arrangeGuides';
import { guideAreaPath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideCardGrid } from './GuideCard';

/** How many staff picks "Start here" shows, and how many cards each area shows (board A11). */
const startHereMost = 3;
const areaCardsMost = 4;

/**
 * One area's section: heading, line, the link to its page and its first cards.
 *
 * @param props.area - the live area
 * @param props.guides - its live guides, in order
 * @returns the section
 */
function AreaSection({ area, guides }: { area: GuideAreaEntry; guides: GuideEntry[] }) {
  const { t } = useGuidesTranslation();
  const headingId = `guide-area-${area.entryKey}`;
  const title = withBrand(area.content.title);
  return (
    <section aria-labelledby={headingId} className="flex flex-col gap-4">
      <div className="flex flex-wrap items-end justify-between gap-x-6 gap-y-2">
        <div {...languageAttributes(area.languageCode)} className="flex min-w-0 flex-col gap-1">
          <h2 id={headingId} className="m-0 font-heading type-heading font-bold text-ink-heading">
            {title}
          </h2>
          <p className="m-0 type-body text-ink-muted">{withBrand(area.content.summary)}</p>
        </div>
        <WebsiteLink
          to={guideAreaPath(area.entryKey)}
          aria-label={t('guides.areaLink', { area: title, count: guides.length })}
          className="inline-flex min-h-11 items-center type-label font-semibold text-ink underline underline-offset-3"
        >
          {t('guides.guideCount', { count: guides.length })}
        </WebsiteLink>
      </div>
      <GuideCardGrid guides={guides.slice(0, areaCardsMost)} columns={4} />
    </section>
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
  const { areas, home, guides, readFailed } = useGuides();
  // Step 1: the page's own words from the CMS, the interface's name until staff write a title.
  const title = withBrand(home?.content.title.trim() || t('guides.title'));
  // Step 2: staff's picks for this page, and each area's name for their cards.
  const picks = guides
    .filter((guide) => guide.content.picks.includes('guides_home'))
    .slice(0, startHereMost);
  const areaTitles = new Map(areas.map((area) => [area.entryKey, area.content.title]));
  return (
    <PageContainer className="flex flex-col gap-12 pt-8 pb-16">
      <title>
        {tCommon('shell.pageTitle', { title: home?.content.search?.title.trim() || title })}
      </title>
      <header {...languageAttributes(home?.languageCode)} className="flex flex-col gap-3">
        <h1 className="m-0 page-title text-ink-heading">{title}</h1>
        {home !== undefined && (
          <p className="m-0 type-long text-ink-muted">{withBrand(home.content.summary)}</p>
        )}
      </header>
      {readFailed && <Notice tone="error">{tCommon('website.readFailed')}</Notice>}
      {picks.length > 0 && (
        <section aria-labelledby="guides-start-here" className="flex flex-col gap-4">
          <h2
            id="guides-start-here"
            className="m-0 font-heading type-heading font-bold text-ink-heading"
          >
            {t('guides.startHere')}
          </h2>
          <GuideCardGrid guides={picks} columns={3} areaTitles={areaTitles} />
        </section>
      )}
      {/* Step 3: one section per area that has live guides. */}
      {areas.map((area) => {
        const areaGuides = guides.filter((guide) => guide.content.area === area.entryKey);
        if (areaGuides.length === 0) return null;
        return <AreaSection key={area.entryKey} area={area} guides={areaGuides} />;
      })}
    </PageContainer>
  );
}
