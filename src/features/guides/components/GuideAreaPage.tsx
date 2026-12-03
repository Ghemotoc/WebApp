/**
 * GuideAreaPage: /<country>/<language>/guides/<area>, every guide in one area (story GUIDES-2;
 * board A12).
 *
 * From the top: the breadcrumb (Guides / Area), the area's name and line with how many guides it
 * holds, then its guides as rows in staff's order, each with its title, card line, level ("First
 * steps" or "Going further") and reading time, and last the other areas as links. An area with no
 * live guide, or an address that isn't an area, shows GuideMissing; the short address of a guide
 * ("/guides/<guide>") opens the guide at its full address.
 * Who shows it: GuidesRoutes (the router's "guides/*"). What it calls: useGuides, GuidesBreadcrumb, MetaLine.
 */
import { useTranslation } from 'react-i18next';
import { Navigate } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { PageContainer } from '@/components/ui/PageContainer';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import { useGuides } from '../hooks/useGuides';
import type { GuideAreaEntry, GuideEntry } from '../lib/arrangeGuides';
import { guideAreaPath, guidePath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideMissing } from './GuideMissing';
import { GuidesBreadcrumb } from './GuidesBreadcrumb';

/**
 * One guide as a row: title link, card line and the meta line.
 *
 * @param props.guide - the live guide
 * @returns the list item
 */
function GuideRow({ guide }: { guide: GuideEntry }) {
  const { t } = useGuidesTranslation();
  const facts = [
    { text: t(`guides.levels.${guide.content.level}`) },
    { text: t('guides.minutes', { count: guide.content.minutes }) },
  ];
  return (
    <li
      {...languageAttributes(guide.languageCode)}
      className="flex flex-col gap-1 border-b border-border py-4 last:border-b-0"
    >
      <WebsiteLink
        to={guidePath(guide.content.area, guide.entryKey)}
        className="font-heading type-subheading font-bold text-ink-heading underline-offset-3 hover:underline"
      >
        {withBrand(guide.content.title)}
      </WebsiteLink>
      <p className="m-0 type-body text-ink-muted">{withBrand(guide.content.summary)}</p>
      <MetaLine facts={facts} label={t('guides.cardFacts')} />
    </li>
  );
}

/**
 * The other areas, as quiet buttons (board A12 "Other areas").
 *
 * @param props.areas - the other live areas that hold guides
 * @returns the section, or nothing when there is no other area
 */
function OtherAreas({ areas }: { areas: GuideAreaEntry[] }) {
  const { t } = useGuidesTranslation();
  if (areas.length === 0) return null;
  return (
    <section aria-labelledby="guides-other-areas" className="flex flex-col gap-4">
      <h2
        id="guides-other-areas"
        className="m-0 font-heading type-subheading font-bold text-ink-heading"
      >
        {t('guides.otherAreas')}
      </h2>
      <ul className="m-0 flex list-none flex-wrap gap-3 p-0">
        {areas.map((area) => (
          <li key={area.entryKey} {...languageAttributes(area.languageCode)}>
            <WebsiteLink
              to={guideAreaPath(area.entryKey)}
              className={buttonClassName({ variant: 'secondary' })}
            >
              {withBrand(area.content.title)}
            </WebsiteLink>
          </li>
        ))}
      </ul>
    </section>
  );
}

/**
 * The area's own page once it is known.
 *
 * @param props.area - the live area
 * @param props.guides - its guides, in order
 * @param props.otherAreas - the other areas that hold guides
 * @returns the page's content
 */
function AreaContent(props: {
  area: GuideAreaEntry;
  guides: GuideEntry[];
  otherAreas: GuideAreaEntry[];
}) {
  const { t: tCommon } = useTranslation();
  const { t } = useGuidesTranslation();
  const { area, guides } = props;
  const title = withBrand(area.content.title);
  return (
    <>
      <title>
        {tCommon('shell.pageTitle', { title: area.content.search?.title.trim() || title })}
      </title>
      <GuidesBreadcrumb steps={[{ label: title }]} />
      <header {...languageAttributes(area.languageCode)} className="flex flex-col gap-3">
        <h1 className="m-0 page-title text-ink-heading">{title}</h1>
        <p className="m-0 type-long text-ink-muted">{withBrand(area.content.summary)}</p>
        <p className="m-0 type-meta text-ink-muted">
          {t('guides.guideCount', { count: guides.length })}
        </p>
      </header>
      <ul className="m-0 flex list-none flex-col rounded-card border border-border bg-surface px-4 py-0 shadow-card sm:px-6">
        {guides.map((guide) => (
          <GuideRow key={guide.entryKey} guide={guide} />
        ))}
      </ul>
      <OtherAreas areas={props.otherAreas} />
    </>
  );
}

/**
 * Renders the page.
 *
 * @param props.areaKey - the area's address, from GuidesRoutes
 * @returns the area page, GuideMissing, or nothing while it loads
 */
export function GuideAreaPage({ areaKey }: { areaKey: string }) {
  const { areas, guides, isLoaded, readFailed } = useGuides();
  // Step 1: the area and its guides; an area holding none counts as missing.
  const area = areas.find((candidate) => candidate.entryKey === areaKey);
  const areaGuides = guides.filter((guide) => guide.content.area === areaKey);
  // Step 2: the other areas that hold guides, for the links at the foot.
  const otherAreas = areas.filter(
    (candidate) =>
      candidate.entryKey !== areaKey &&
      guides.some((guide) => guide.content.area === candidate.entryKey),
  );
  const isShown = area !== undefined && areaGuides.length > 0;
  // Step 3: "/guides/<guide>", the short address the spec lists as older, opens the guide at
  // its full address instead of saying it is missing.
  const guideHere = guides.find((guide) => guide.entryKey === areaKey);
  const linkTo = useWebsiteLink();
  if (!isShown && guideHere !== undefined) {
    return <Navigate replace to={linkTo(guidePath(guideHere.content.area, guideHere.entryKey))} />;
  }
  return (
    // Board A12: one centred column (the board's 800 px; the narrow page column is 760 px).
    <PageContainer narrow className="flex flex-col gap-8 pt-8 pb-16">
      {isShown && <AreaContent area={area} guides={areaGuides} otherAreas={otherAreas} />}
      {!isShown && (readFailed || isLoaded) && <GuideMissing readFailed={readFailed} />}
    </PageContainer>
  );
}
