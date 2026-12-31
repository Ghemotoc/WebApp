/**
 * GuidePage: /<country>/<language>/guides/<area>/<guide>, one writing guide (story GUIDES-2;
 * redrawn in NEWLOOK-4d to boards A13 for members and A14 for visitors of the website new look).
 *
 * Two columns from 1200 px (the board's 760 px article and 360 px side column, 96 px apart), one
 * below. The article column, from the top: the breadcrumb (Guides › Area › Guide), the title (the
 * page's one h1), the answer line (the subtitle, or the card line when it is empty), the byline,
 * the intro and the numbered steps with the classic example after the first (GuideSteps), Try it,
 * "Next" (two related guides) with a link to tell the team something is wrong (Contact us: guides
 * are staff content, so there is no Report button) and, for visitors only, the sign-up band. The
 * side column holds "In this guide" (GuideContents). A guide address under the wrong area shows
 * GuideMissing; the server marks it noindex (server/guide-head.ts). Opening a guide counts
 * guide_opened for it, once per guide shown (GUIDES-6; docs/analytics-events.md).
 * Who shows it: GuidesRoutes (the router's "guides/*"). What it calls: useGuide for
 * this guide, useGuides for the cards under "Next", the area and the author (S1-E5-42), trackEvent
 * and the Guide* parts.
 */
import { useEffect } from 'react';

import { SearchTitle } from '@/components/ui/SearchTitle';
import { PageContainer } from '@/components/ui/PageContainer';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { withBrand } from '@/features/website/lib/brandText';
import { trackEvent } from '@/lib/analytics/track';
import { languageAttributes } from '@/lib/text-direction';

import { useGuide } from '../hooks/useGuide';
import { useGuides, type GuidesState } from '../hooks/useGuides';
import { nextGuidesFor, type GuideCardEntry, type GuideEntry } from '../lib/arrangeGuides';
import { guideAreaPath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideByline } from './GuideByline';
import { GuideCardGrid } from './GuideCard';
import { GuideContents } from './GuideContents';
import { GuideJoinBand } from './GuideJoinBand';
import { GuideMissing } from './GuideMissing';
import { GuidesBreadcrumb } from './GuidesBreadcrumb';
import { GuideSteps } from './GuideSteps';
import { GuideTryIt } from './GuideTryIt';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';

/**
 * "Next": up to two other guides, each with its area's name, then the link to tell the team
 * something is wrong (board A13: the link sits under the cards, 12 px below).
 *
 * @param props.guides - the guides to show
 * @param props.state - the live areas, for their names
 * @returns the section
 */
function NextGuides({ guides, state }: { guides: GuideCardEntry[]; state: GuidesState }) {
  const { t } = useGuidesTranslation();
  const areaTitles = new Map(state.areas.map((area) => [area.entryKey, area.content.title]));
  return (
    <section aria-labelledby="guide-next" className="flex flex-col gap-3">
      {guides.length > 0 && (
        <>
          <h2 id="guide-next" className="m-0 type-heading text-ink-heading">
            {t('guides.next')}
          </h2>
          <GuideCardGrid guides={guides} columns={2} areaTitles={areaTitles} />
        </>
      )}
      <p className="m-0 type-meta">
        <WebsiteLink
          to="/contact"
          className="inline-flex min-h-6 items-center font-semibold text-link underline underline-offset-3"
        >
          {t('guides.report')}
        </WebsiteLink>
      </p>
    </section>
  );
}

/**
 * The title block: breadcrumb, h1, answer line and byline (board A13 header.col-16).
 *
 * @param props.guide - the live guide
 * @param props.state - the live areas and authors
 * @returns the header
 */
function GuideHeader({ guide, state }: { guide: GuideEntry; state: GuidesState }) {
  const { content } = guide;
  const title = withBrand(content.title);
  // The trail's area, the credited author and the answer line.
  const area = state.areas.find((candidate) => candidate.entryKey === content.area);
  const author = state.authors.find((candidate) => candidate.entryKey === content.author);
  const answer = withBrand(content.subtitle.trim() || content.summary);
  return (
    <header className="flex flex-col gap-4">
      <GuidesBreadcrumb
        steps={[
          { label: withBrand(area?.content.title ?? ''), to: guideAreaPath(content.area) },
          { label: title },
        ]}
      />
      <h1 className="m-0 type-title text-ink-heading min-[600px]:type-display min-[1200px]:type-display-2">
        {title}
      </h1>
      <p className="m-0 type-lead text-ink">{answer}</p>
      <GuideByline author={author} updatedOn={guide.showFrom} minutes={content.minutes} />
    </header>
  );
}

/**
 * The guide itself once it is known: the article column and the side column.
 *
 * @param props.guide - the live guide
 * @param props.state - every live guide's card, the areas and the authors
 * @returns the two columns
 */
function GuideArticle({ guide, state }: { guide: GuideEntry; state: GuidesState }) {
  const { t } = useGuidesTranslation();
  const { content } = guide;
  // Step 1: count the opening once for each guide shown (a daily total, no person).
  useEffect(() => {
    trackEvent('guide_opened', { guide: guide.entryKey });
  }, [guide.entryKey]);
  // Step 2: the footer's summary names the guide and its author (FOOTER-SEO-1).
  const author = state.authors.find((candidate) => candidate.entryKey === content.author);
  useFooterPageValues({
    guideTitle: withBrand(content.title),
    guideAuthor: author === undefined ? '' : withBrand(author.content.name),
  });
  // Step 3: the article column, then the side column.
  return (
    <>
      {/* SEO-FIX-4: the search title with "Writing guides" and the site's name where they fit. */}
      <SearchTitle
        title={content.search?.title.trim() || withBrand(content.title)}
        kind="guide"
        language={guide.languageCode}
      />
      <div className="flex min-w-0 flex-col gap-12">
        <article {...languageAttributes(guide.languageCode)} className="flex flex-col gap-12">
          <GuideHeader guide={guide} state={state} />
          <GuideSteps
            intro={content.intro}
            steps={content.steps}
            example={content.example}
            language={guide.languageCode}
          />
        </article>
        <GuideTryIt tryIt={content.tryIt} guideKey={guide.entryKey} language={guide.languageCode} />
        <NextGuides guides={nextGuidesFor(guide, state.guides)} state={state} />
        <GuideJoinBand guideKey={guide.entryKey} />
      </div>
      <aside aria-label={t('guides.asideLabel')} className="flex min-w-0 flex-col gap-5">
        <GuideContents steps={content.steps} />
      </aside>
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
  // Step 1: this guide in full, and the cards, areas and authors around it, read side by side.
  const { guide, ...read } = useGuide(guideKey);
  const state = useGuides();
  // Step 2: a guide shows only at its own area's address, so each guide has one address, and only
  // while that area is live. It doesn't wait for the cards, which only "Next" needs.
  const isAtItsAddress =
    guide?.content.area === areaKey && state.areas.some((area) => area.entryKey === areaKey);
  // Step 3: it isn't here once both reads have ended without it.
  const hasEnded = (read.isLoaded || read.readFailed) && (state.isLoaded || state.readFailed);
  return (
    // Board A13 .art: the 760 px article and the 360 px side column, 96 px apart, from 1200 px.
    <PageContainer className="grid grid-cols-1 items-start gap-12 pt-12 pb-24 min-[1200px]:grid-cols-[minmax(0,760px)_360px] min-[1200px]:gap-24">
      {isAtItsAddress && <GuideArticle guide={guide} state={state} />}
      {!isAtItsAddress && hasEnded && (
        <GuideMissing readFailed={read.readFailed || state.readFailed} />
      )}
    </PageContainer>
  );
}
