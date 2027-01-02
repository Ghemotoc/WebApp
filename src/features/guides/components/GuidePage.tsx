/**
 * GuidePage: /<country>/<language>/guides/<area>/<guide>, one writing guide (story GUIDES-2;
 * redrawn in S1-E11-123 to boards A13n-Guide and A13n-GuidePhone, the look Robert approved on
 * 28 Dec 2026).
 *
 * From the top: the breadcrumb (Guides › Area), the title (the page's one h1), the answer line
 * (the subtitle, or the card line when it is empty) and the byline across the page; the contents
 * beside the steps, or in a bar above them under 1200 px (GuideReading); then, across the page
 * again, the exercise (GuideTryIt), the book that shows the idea (GuideBook), "Next" (up to three
 * guides) with a link to tell the team something is wrong (Contact us: guides are staff content,
 * so there is no Report button) and, for visitors only, the sign-up band. A guide address under
 * the wrong area shows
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
import { GuideBook } from './GuideBook';
import { GuideByline } from './GuideByline';
import { GuideCardGrid } from './GuideCard';
import { GuideJoinBand } from './GuideJoinBand';
import { GuideMissing } from './GuideMissing';
import { GuideReading } from './GuideReading';
import { GuidesBreadcrumb } from './GuidesBreadcrumb';
import { GuideTopPicture } from './GuideTopPicture';
import { GuideTryIt } from './GuideTryIt';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';

/**
 * "Next": up to three other guides, each with its area's name, then the link to tell the team
 * something is wrong under the cards.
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
          <h2 id="guide-next" className="m-0 type-h2 text-ink-heading">
            {t('guides.next')}
          </h2>
          <GuideCardGrid guides={guides} columns={3} areaTitles={areaTitles} />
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
 * The title block: breadcrumb, h1, answer line and byline, with the guide's picture beside them from
 * 1200 px (S1-E11-126). Without a picture the words have the full width.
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
    <header
      {...languageAttributes(guide.languageCode)}
      className="flex flex-col gap-8 min-[1200px]:flex-row min-[1200px]:items-center min-[1200px]:justify-between min-[1200px]:gap-20"
    >
      <div className="flex min-w-0 flex-col gap-4">
        <GuidesBreadcrumb
          steps={[{ label: withBrand(area?.content.title ?? ''), to: guideAreaPath(content.area) }]}
        />
        <h1 className="m-0 type-title wrap-anywhere text-ink-heading min-[600px]:type-display min-[1200px]:type-display-2">
          {title}
        </h1>
        <p className="m-0 type-lead text-ink">{answer}</p>
        <GuideByline author={author} updatedOn={guide.showFrom} minutes={content.minutes} />
      </div>
      <GuideTopPicture content={content} language={guide.languageCode} />
    </header>
  );
}

/**
 * The guide itself once it is known.
 *
 * @param props.guide - the live guide
 * @param props.state - every live guide's card, the areas and the authors
 * @returns the page's parts, from the title to the sign-up band
 */
function GuideArticle({ guide, state }: { guide: GuideEntry; state: GuidesState }) {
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
  // Step 3: the title, the steps with their contents, then what comes after them.
  return (
    <>
      {/* SEO-FIX-4: the search title with "Writing guides" and the site's name where they fit. */}
      <SearchTitle
        title={content.search?.title.trim() || withBrand(content.title)}
        kind="guide"
        language={guide.languageCode}
      />
      <article className="flex min-w-0 flex-col gap-10 min-[1200px]:gap-16">
        <GuideHeader guide={guide} state={state} />
        <GuideReading content={content} language={guide.languageCode} />
      </article>
      <GuideTryIt tryIt={content.tryIt} guideKey={guide.entryKey} language={guide.languageCode} />
      {content.example !== undefined && (
        <GuideBook example={content.example} language={guide.languageCode} />
      )}
      <NextGuides guides={nextGuidesFor(guide, state.guides)} state={state} />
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
    // At least as tall as the window: the footer stays below the first screen while the guide is
    // on its way, so it never shows for a moment and jumps down (S1-E5-46).
    <PageContainer className="flex min-h-dvh flex-col gap-12 pt-8 pb-24 md:gap-16 min-[1200px]:pt-12">
      {isAtItsAddress && <GuideArticle guide={guide} state={state} />}
      {!isAtItsAddress && hasEnded && (
        <GuideMissing readFailed={read.readFailed || state.readFailed} />
      )}
    </PageContainer>
  );
}
