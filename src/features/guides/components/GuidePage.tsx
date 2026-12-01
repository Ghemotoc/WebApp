/**
 * GuidePage: /<country>/<language>/guides/<area>/<guide>, one writing guide (story GUIDES-2; boards
 * A13 for members and A14 for visitors).
 *
 * From the top: the breadcrumb (Guides / Area / Guide), the title (the page's one h1), the answer
 * line (the subtitle, or the card line when it is empty), the byline, the intro, the numbered
 * steps with the classic example after the first, Try it, "Next" (two related guides), a link to
 * tell the team something is wrong (Contact us: guides are staff content, so there is no Report
 * button) and, for visitors only, the sign-up band. A guide address under the wrong area shows
 * GuideMissing; the server marks it noindex (server/guide-head.ts). Opening a guide counts
 * guide_opened for it, once per guide shown (GUIDES-6; docs/analytics-events.md).
 * Who shows it: GuidesRoutes (the router's "guides/*"). What it calls: useGuides, trackEvent and
 * the Guide* parts.
 */
import { useEffect } from 'react';
import { useTranslation } from 'react-i18next';

import { PageContainer } from '@/components/ui/PageContainer';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { withBrand } from '@/features/website/lib/brandText';
import { trackEvent } from '@/lib/analytics/track';
import { languageAttributes } from '@/lib/text-direction';

import { useGuides, type GuidesState } from '../hooks/useGuides';
import { nextGuidesFor, type GuideEntry } from '../lib/arrangeGuides';
import { guideAreaPath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideByline } from './GuideByline';
import { GuideCardGrid } from './GuideCard';
import { GuideJoinBand } from './GuideJoinBand';
import { GuideMissing } from './GuideMissing';
import { GuidesBreadcrumb } from './GuidesBreadcrumb';
import { GuideSteps } from './GuideSteps';
import { GuideTryIt } from './GuideTryIt';

/**
 * "Next": up to two other guides, each with its area's name.
 *
 * @param props.guides - the guides to show
 * @param props.state - every live guide and area, for the area names
 * @returns the section, or nothing when there is no other guide
 */
function NextGuides({ guides, state }: { guides: GuideEntry[]; state: GuidesState }) {
  const { t } = useGuidesTranslation();
  if (guides.length === 0) return null;
  const areaTitles = new Map(state.areas.map((area) => [area.entryKey, area.content.title]));
  return (
    <section aria-labelledby="guide-next" className="flex flex-col gap-4">
      <h2 id="guide-next" className="m-0 font-heading type-heading font-bold text-ink-heading">
        {t('guides.next')}
      </h2>
      <GuideCardGrid guides={guides} columns={2} areaTitles={areaTitles} />
    </section>
  );
}

/**
 * The guide itself once it is known.
 *
 * @param props.guide - the live guide
 * @param props.state - every live guide, area and author
 * @returns the page's content
 */
function GuideArticle({ guide, state }: { guide: GuideEntry; state: GuidesState }) {
  const { t: tCommon } = useTranslation();
  const { t } = useGuidesTranslation();
  const { content } = guide;
  const title = withBrand(content.title);
  // Step 1: the trail's area, the credited author and the answer line.
  const area = state.areas.find((candidate) => candidate.entryKey === content.area);
  const author = state.authors.find((candidate) => candidate.entryKey === content.author);
  const answer = withBrand(content.subtitle.trim() || content.summary);
  // Step 2: count the opening once for each guide shown (a daily total, no person).
  useEffect(() => {
    trackEvent('guide_opened', { guide: guide.entryKey });
  }, [guide.entryKey]);
  return (
    <>
      <title>{tCommon('shell.pageTitle', { title: content.search?.title.trim() || title })}</title>
      <GuidesBreadcrumb
        steps={[
          { label: withBrand(area?.content.title ?? ''), to: guideAreaPath(content.area) },
          { label: title },
        ]}
      />
      <article {...languageAttributes(guide.languageCode)} className="flex flex-col gap-8">
        <header className="flex flex-col gap-3">
          <h1 className="m-0 page-title text-ink-heading">{title}</h1>
          <p className="m-0 type-long text-ink">{answer}</p>
          <GuideByline author={author} updatedOn={guide.showFrom} minutes={content.minutes} />
        </header>
        <CmsMarkdown markdown={content.intro} language={guide.languageCode} />
        <GuideSteps steps={content.steps} example={content.example} language={guide.languageCode} />
        <GuideTryIt tryIt={content.tryIt} guideKey={guide.entryKey} />
        <NextGuides guides={nextGuidesFor(guide, state.guides)} state={state} />
        <p className="m-0 type-meta">
          <WebsiteLink
            to="/contact"
            className="inline-flex min-h-6 items-center text-link underline underline-offset-3"
          >
            {t('guides.report')}
          </WebsiteLink>
        </p>
      </article>
      <GuideJoinBand guideKey={guide.entryKey} />
    </>
  );
}

/** Which guide the address asks for, from GuidesRoutes. */
interface GuidePageProps {
  areaKey: string;
  guideKey: string;
}

/**
 * Renders the page.
 *
 * @param props.areaKey - the address of the area the guide was asked for under
 * @param props.guideKey - the guide's address
 * @returns the guide, GuideMissing, or nothing while it loads
 */
export function GuidePage({ areaKey, guideKey }: GuidePageProps) {
  const state = useGuides();
  // A guide shows only at its own area's address, so each guide has one address.
  const guide = state.guides.find(
    (candidate) => candidate.entryKey === guideKey && candidate.content.area === areaKey,
  );
  return (
    // Board A13: one centred column (the board's 800 px; the narrow page column is 760 px).
    <PageContainer narrow className="flex flex-col gap-8 pt-8 pb-16">
      {guide !== undefined && <GuideArticle guide={guide} state={state} />}
      {guide === undefined && (state.readFailed || state.isLoaded) && (
        <GuideMissing readFailed={state.readFailed} />
      )}
    </PageContainer>
  );
}
