/**
 * WebsiteHomePage: the public home page at "/" (story S1-E5-08; NEWLOOK-3b, board A02).
 *
 * What it shows, top to bottom, in Robert's order for the landing (4 Dec 2026, 12:52 UTC): the
 * title and passage (LandingHero), the faces strip and the facts line (LandingFacts; HERO-2), "Everything a story needs"
 * (LandingStoryParts), Trending, "Start in 3 steps" (LandingSteps), Completed,
 * "What you get, free" (LandingStay), "Before you join" (the questions, one open at a time, with
 * FAQPage data for search engines) and the closing band (LandingClosing, S1-E11-85), then the
 * footer. No adverts anywhere on this
 * page (Robert, same message). Every word of the page comes only from the published CMS content
 * for the visitor's market and language (S1-E11-06, S1-E11-12; decided 17 Oct 2026, 19:14); a
 * block whose words are empty is left out. Shelf titles, the links under "Before you join" and the
 * top bar are interface text from the locale files. The shelves keep to ratings, blocks and
 * removed content (S1-E5-01) and end with "View more" (S1-E5-09).
 * A signed-in member sees their own Home here instead, MemberHomePage (board A01, user story 1.1;
 * until 25 Nov 2026 they were sent to /hub, TRIAL-WALL, 23 Nov 2026). Its code loads only for them.
 * Who shows it: the router for "/". What it calls: useWebsiteContent for the home page and the
 * questions, the Landing* blocks and the two shelves; the shared footer follows (NIGHT-2).
 */
import { useTranslation } from 'react-i18next';
import { lazy, Suspense } from 'react';
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { SearchTitle } from '@/components/ui/SearchTitle';
import { SplitHeadingWords } from '@/components/ui/SplitHeadingWords';
import { brand } from '@/config/brand';
import { BooksOnce } from '@/features/discovery/components/BooksOnce';
import { useSession } from '@/features/auth/hooks/useSession';
import { useLandingClassicsCount } from '@/features/landing-pages/hooks/useLandingClassicsCount';
import { fillClassicsCount } from '@/features/landing-pages/lib/classicsCount';
import {
  homePageContentSchema,
  questionContentSchema,
  type HomePageContent,
  type QuestionContent,
} from '@/schemas/websiteContent';

import { useWebsiteContent, type ParsedEntry } from '../hooks/useWebsiteContent';
import { withBrand } from '../lib/brandText';

import { CompletedShelf, HomeShelves, TrendingShelf } from './HomeShelves';
import { LandingClosing } from './landing/LandingClosing';
import { LandingFacts } from './landing/LandingFacts';
import { LandingHero } from './landing/LandingHero';
import { LandingStay } from './landing/LandingStay';
import { LandingSteps } from './landing/LandingSteps';
import { LandingStoryParts } from './landing/LandingStoryParts';
import { LandingStyles } from './landing/LandingStyles';
import { QuestionList } from './QuestionList';
import { QuestionsStructuredData } from './QuestionsStructuredData';

/** Where the questions sit on the page, for links that jump straight to them. */
const homeQuestionsAnchor = 'questions';

/**
 * The questions marked for the home page (S1-E11-12), for "Before you join". An answer may hold
 * {{classicsCount}}, which shows the live number of classics (S1-E11-85).
 *
 * @returns the questions, in their order; empty while loading or when none is marked
 */
function useHomeQuestions(): ParsedEntry<QuestionContent>[] {
  const { entries } = useWebsiteContent('question', questionContentSchema);
  const classicsCount = useLandingClassicsCount();
  return entries
    .filter((entry) => entry.content.showOn !== 'help')
    .map((entry) => ({
      ...entry,
      content: {
        ...entry.content,
        answer: fillClassicsCount(entry.content.answer, classicsCount, entry.languageCode),
      },
    }));
}

/** The two links under "Before you join", after the line with the address (board A02). */
const moreHelpLinks = [
  { href: '/help', labelKey: 'website.moreHelp.help' },
  { href: '/report', labelKey: 'website.moreHelp.report' },
] as const;

/**
 * Where to go when the questions don't answer it: the support address, Help and the report form
 * for people without an account. They are navigation, like the footer, so their words are
 * interface text rather than CMS text (G5b); the address comes from the brand settings.
 *
 * @returns the line and the links
 */
function MoreHelpLinks() {
  const { t } = useTranslation();
  return (
    <nav aria-label={t('website.moreHelp.label')} className="flex flex-col gap-2">
      <p className="m-0 text-ink">
        {t('website.moreHelp.anythingElse')}{' '}
        <a
          href={`mailto:${brand.contactEmail}`}
          className="font-semibold text-link underline underline-offset-4"
        >
          {brand.contactEmail}
        </a>
      </p>
      <ul className="m-0 flex list-none flex-col p-0">
        {moreHelpLinks.map((link) => (
          <li key={link.href}>
            <Link
              to={link.href}
              className="inline-flex min-h-11 items-center font-semibold text-link underline underline-offset-4"
            >
              {t(link.labelKey)}
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}

/**
 * "Before you join": the questions marked for the home page, under the page's own heading.
 *
 * @returns the section, or nothing when no question is marked for the home page
 */
function HomeQuestions({
  page,
  questions,
}: {
  page: HomePageContent;
  questions: ParsedEntry<QuestionContent>[];
}) {
  if (questions.length === 0) return null;
  return (
    <section
      id={homeQuestionsAnchor}
      aria-labelledby="questions-heading"
      className="grid scroll-mt-6 gap-6 lg:grid-cols-[minmax(0,1fr)_minmax(0,2fr)] lg:gap-12"
    >
      {/* The heading and where else to ask on one side, the questions on the other (board). */}
      <div className="flex flex-col gap-4">
        <h2
          id="questions-heading"
          className="m-0 type-h2 text-ink-heading sm:type-title lg:type-display"
        >
          {/* Beside the questions: at most three words a line (SPLIT-HEADINGS; Robert, 14 Dec 2026). */}
          <SplitHeadingWords heading={withBrand(page.questionsHeading)} />
        </h2>
        <MoreHelpLinks />
      </div>
      <QuestionList questions={questions} groupName="home-questions" />
      <QuestionsStructuredData questions={questions} />
    </section>
  );
}

/**
 * The blocks above Trending: "Everything a story needs", when staff filled it in.
 *
 * @returns the block, or nothing
 */
function StoryPartsBlock({ page, language }: { page: HomePageContent; language: string }) {
  if (page.storyParts === undefined || page.storyParts.heading.trim() === '') return null;
  return <LandingStoryParts parts={page.storyParts} language={language} />;
}

/**
 * The CMS sections, once the home page has arrived, in the landing's order.
 *
 * @returns the hero, the blocks and the rows
 */
function HomeSections({ entry }: { entry: ParsedEntry<HomePageContent> }) {
  const { content: page, languageCode } = entry;
  const questions = useHomeQuestions();
  // A block whose heading is empty is left out, so a half-written page never shows a gap.
  const steps = page.steps?.heading.trim() === '' ? undefined : page.steps;
  const stay = page.stay?.heading.trim() === '' ? undefined : page.stay;
  const closing = page.closing?.heading.trim() === '' ? undefined : page.closing;
  return (
    // Completed leaves out the books that Trending shows (S1-E20-05).
    <BooksOnce>
      <LandingStyles />
      <LandingHero page={page} language={languageCode} />
      <LandingFacts />
      <StoryPartsBlock page={page} language={languageCode} />
      <TrendingShelf />
      {steps !== undefined && <LandingSteps steps={steps} language={languageCode} />}
      <CompletedShelf />
      {stay !== undefined && (
        <LandingStay stay={stay} parts={page.storyParts} language={languageCode} />
      )}
      <HomeQuestions page={page} questions={questions} />
      {closing !== undefined && <LandingClosing closing={closing} language={languageCode} />}
    </BooksOnce>
  );
}

/**
 * The tab's title: the search title staff gave the home page (S1-E11-37), or its headline, with
 * the site's name after it (SEO-FIX-4: never the site's name alone, which Bing found too short).
 * server/website-head.ts writes the same text, so the tab and search results agree.
 *
 * @param content - the live home page, or undefined while it loads
 * @returns the title element
 */
function HomeSearchTitle({ content }: { content: HomePageContent | undefined }) {
  const searchTitle = content?.search?.title.trim() ?? '';
  const headline = `${content?.headlineFirst ?? ''} ${content?.headlineSecond ?? ''}`.trim();
  return <SearchTitle title={withBrand(searchTitle || headline)} />;
}

/**
 * Home for a signed-in member (board A01), loaded only when someone signed in opens "/", so a
 * visitor's page carries none of its code.
 */
const MemberHomePage = lazy(async () => ({
  default: (await import('@/features/hub/components/MemberHomePage')).MemberHomePage,
}));

/**
 * Renders the page: the member's Home when signed in, the public home page otherwise (Robert,
 * 23 Nov 2026: "when people are signed in and they go to [the site], they don't go to their signed
 * out page, they go to the signed in page for home"; user story 1.1 puts that page at "/").
 *
 * @returns the page
 */
export function WebsiteHomePage() {
  const { userId } = useSession();
  if (userId !== null) {
    return (
      <Suspense fallback={<PagePlaceholder />}>
        <MemberHomePage />
      </Suspense>
    );
  }
  return <PublicHomePage />;
}

/**
 * Renders the public home page.
 *
 * @returns the page
 */
function PublicHomePage() {
  const { t } = useTranslation();
  const { entries, isLoaded, readFailed } = useWebsiteContent('home_page', homePageContentSchema);
  const homePage = entries.find((entry) => entry.entryKey === 'home');
  // Grey blocks at the page's height until the words arrive (SPEED-2).
  if (!isLoaded && !readFailed) return <PagePlaceholder />;
  return (
    <PageContainer className="tmc-rise flex flex-col gap-16 pb-16 lg:gap-24 lg:pb-24">
      <HomeSearchTitle content={homePage?.content} />
      {homePage !== undefined && <HomeSections entry={homePage} />}
      {homePage === undefined && readFailed && (
        <>
          {/* No copy at all: say so plainly, and still show the stories. */}
          <h1 className="m-0 pt-12 type-display text-ink-heading">{t('home.welcome')}</h1>
          <Notice tone="error">{t('website.readFailed')}</Notice>
          <BooksOnce>
            <HomeShelves />
          </BooksOnce>
        </>
      )}
    </PageContainer>
  );
}
