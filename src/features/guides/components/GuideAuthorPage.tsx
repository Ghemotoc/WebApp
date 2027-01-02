/**
 * GuideAuthorPage: /<country>/<language>/guides/authors/<name>, a guide author's short page (story
 * GUIDES-3; redrawn in NEWLOOK-4d to board A15 of the website new look).
 *
 * Google asks for accurate bylines and an author page. This one opens on a full-width sky band
 * (dark grey at night): the initial in a 144 px white circle with a Revolver ring (no photo, and
 * never a generated one), the breadcrumb, the name as the person chooses to be credited, a few
 * lines on their writing and one line of facts ("Founder · 4 guides · updated 16 November 2026",
 * the day their newest live guide went live). Below it, "Guides by <name>": their live guides as
 * cards, four a row. An author who isn't live shows GuideMissing.
 * Who shows it: GuidesRoutes (the router's "guides/*"). What it calls: useGuides,
 * GuidesBreadcrumb, GuideCardGrid.
 */

import { SearchTitle } from '@/components/ui/SearchTitle';
import { PageContainer } from '@/components/ui/PageContainer';
import { withBrand } from '@/features/website/lib/brandText';
import { firstLetterOf } from '@/lib/first-letter';
import { formatCalendarDate } from '@/lib/local-time';
import { languageAttributes } from '@/lib/text-direction';

import { useGuides, type GuidesState } from '../hooks/useGuides';
import type { GuideAuthorEntry, GuideCardEntry } from '../lib/arrangeGuides';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideCardGrid } from './GuideCard';
import { GuideMissing } from './GuideMissing';
import { GuidesBreadcrumb } from './GuidesBreadcrumb';

/**
 * The day the author's work last changed: their newest live guide's day, or their own entry's.
 *
 * @param author - the live author
 * @param guides - their live guides
 * @returns a "YYYY-MM-DD" day
 */
function lastUpdatedOn(author: GuideAuthorEntry, guides: readonly GuideCardEntry[]): string {
  // ISO days sort as text, so the largest is the newest.
  return guides.reduce(
    (newest, guide) => (guide.showFrom > newest ? guide.showFrom : newest),
    author.showFrom,
  );
}

/**
 * The sky band at the top (board A15 .pband2).
 *
 * @param props.author - the live author
 * @param props.guides - their live guides, for the count and the date
 * @returns the band
 */
function AuthorBand({ author, guides }: { author: GuideAuthorEntry; guides: GuideCardEntry[] }) {
  const { t, i18n } = useGuidesTranslation();
  const name = withBrand(author.content.name);
  // Step 1: the facts line, leaving out a role staff left empty.
  const updated = t('guides.updated', {
    date: formatCalendarDate(lastUpdatedOn(author, guides), i18n.language),
  });
  const facts = [
    withBrand(author.content.role),
    t('guides.guideCount', { count: guides.length }),
    updated,
  ];
  // Step 2: the band, its content lined up with the page's 64 px edge.
  return (
    <section className="bg-card-sky text-on-card">
      <PageContainer className="flex flex-col items-start gap-6 py-10 sm:flex-row sm:items-center sm:gap-10">
        <span
          aria-hidden="true"
          className="grid size-36 shrink-0 place-items-center rounded-full border-4 border-on-card bg-paper type-display-1 text-on-card"
        >
          {firstLetterOf(name).toUpperCase()}
        </span>
        <header
          {...languageAttributes(author.languageCode)}
          className="flex min-w-0 flex-col gap-3"
        >
          <GuidesBreadcrumb steps={[{ label: name }]} isOnCard />
          <h1 className="m-0 type-title text-on-card min-[600px]:type-display min-[1200px]:type-display-1">
            {name}
          </h1>
          <p className="m-0 type-lead text-on-card">{withBrand(author.content.bio)}</p>
          <p className="m-0 type-label font-semibold text-on-card">
            {facts.filter((fact) => fact.trim() !== '').join(' · ')}
          </p>
        </header>
      </PageContainer>
    </section>
  );
}

/**
 * The author's own page once they are known.
 *
 * @param props.author - the live author
 * @param props.state - every live guide and area
 * @returns the page's content
 */
function AuthorContent({ author, state }: { author: GuideAuthorEntry; state: GuidesState }) {
  const { t } = useGuidesTranslation();
  const name = withBrand(author.content.name);
  // Step 1: their live guides, in the Guides home's order, each with its area's name.
  const guides = state.guides.filter((guide) => guide.content.author === author.entryKey);
  const areaTitles = new Map(state.areas.map((area) => [area.entryKey, area.content.title]));
  // Step 2: the band, then the cards, which can come a moment later. The page is at least as tall
  // as the window, so the footer doesn't show under the band first and jump (S1-E5-46).
  return (
    <div className="min-h-dvh">
      {/* SEO-FIX-4: "Robert · Author of writing guides · SiteName". */}
      <SearchTitle title={name} kind="guide_author" language={author.languageCode} />
      <AuthorBand author={author} guides={guides} />
      {guides.length > 0 && (
        <PageContainer className="pt-12 pb-16">
          <section aria-labelledby="guide-author-guides" className="flex flex-col gap-4">
            <h2 id="guide-author-guides" className="m-0 type-h2 text-ink-heading">
              {t('guides.authorGuides', { name })}
            </h2>
            <GuideCardGrid guides={guides} columns={4} areaTitles={areaTitles} />
          </section>
        </PageContainer>
      )}
    </div>
  );
}

/**
 * Renders the page.
 *
 * @param props.authorKey - the author's address, from GuidesRoutes
 * @returns the author page, GuideMissing, or nothing while it loads
 */
export function GuideAuthorPage({ authorKey }: { authorKey: string }) {
  const state = useGuides();
  const author = state.authors.find((candidate) => candidate.entryKey === authorKey);
  if (author !== undefined) return <AuthorContent author={author} state={state} />;
  return (
    // At least as tall as the window, so the footer doesn't show first and jump (S1-E5-46).
    <PageContainer narrow className="flex min-h-dvh flex-col gap-8 pt-8 pb-16">
      {(state.readFailed || state.isLoaded) && <GuideMissing readFailed={state.readFailed} />}
    </PageContainer>
  );
}
