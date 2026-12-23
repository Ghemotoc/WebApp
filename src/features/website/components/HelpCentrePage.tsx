/**
 * HelpCentrePage: /help, the help pages by section and the questions marked for Help (story
 * S1-E11-12 criteria 2, 8 and 9; the glass look in G5b, board Help).
 *
 * Top to bottom, as on board J25 (NEWLOOK-12b): a lilac band across the page with the big heading
 * and the wide search field, the sections as Isabelline tiles, then Popular questions beside the
 * "Still stuck?" box with the Plans box under it. The search narrows the tiles and the
 * questions in the browser as the visitor types (helpSearch); a line read by screen readers says
 * how many match. The pages and questions are the published CMS content for the visitor's market
 * and language; the page's own title, labels and the "Still stuck?" links are interface text. One
 * h1, real headings, the content's `lang`. The questions carry FAQPage data for search engines.
 * Who shows it: the router for "/help". What it calls: useWebsiteContent for help pages and
 * questions, matchingHelpPages and matchingQuestions, HelpTopicTiles, QuestionList,
 * QuestionsStructuredData, HelpStillStuck and HelpPlansBox (the plans, Robert, 13 Dec 2026).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { SearchInput } from '@/components/ui/SearchInput';
import { useSearchTitle } from '@/lib/useSearchTitle';
import {
  helpPageContentSchema,
  questionContentSchema,
  type QuestionContent,
} from '@/schemas/websiteContent';

import { useWebsiteContent, type ParsedEntry } from '../hooks/useWebsiteContent';
import { matchingHelpPages, matchingQuestions } from '../lib/helpSearch';

import { HelpPlansBox } from './HelpPlansBox';
import { HelpStillStuck } from './HelpStillStuck';
import { HelpTopicTiles } from './HelpTopicTiles';
import { QuestionList } from './QuestionList';
import { QuestionsStructuredData } from './QuestionsStructuredData';

/**
 * The lilac band with the heading and the wide search field (board J25, kit `.hlband`).
 *
 * @param props.query - what is typed in the field
 * @param props.onQueryChange - called with the new words as the visitor types
 * @returns the page header
 */
function HelpHeader({
  query,
  onQueryChange,
}: {
  query: string;
  onQueryChange: (query: string) => void;
}) {
  const { t } = useTranslation();
  return (
    <header className="bg-hero">
      <PageContainer className="flex flex-col gap-6 pt-12 pb-12 lg:pt-16 lg:pb-14">
        <h1 className="m-0 type-title text-ink-heading min-[600px]:type-display-2 lg:type-display-1">
          {t('website.help.heading')}
        </h1>
        {/* role="search" names the landmark; the results change as the visitor types, so the
            form is never sent anywhere. */}
        <form
          role="search"
          className="w-full max-w-[960px]"
          onSubmit={(event) => event.preventDefault()}
        >
          <SearchInput
            isLarge
            id="help-search"
            label={t('website.help.searchLabel')}
            placeholder={t('website.help.searchPlaceholder')}
            value={query}
            onChange={(event) => onQueryChange(event.target.value)}
          />
        </form>
      </PageContainer>
    </header>
  );
}

/**
 * Popular questions, set straight on the page with a fine line between them (board J25), with
 * their FAQPage data.
 *
 * @param props.questions - the questions left after the search
 * @returns the section, or nothing when no question is left
 */
function PopularQuestions({ questions }: { questions: ParsedEntry<QuestionContent>[] }) {
  const { t } = useTranslation();
  if (questions.length === 0) return null;
  return (
    <section aria-labelledby="help-questions" className="flex min-w-0 flex-col gap-4">
      <h2 id="help-questions" className="m-0 font-heading type-heading text-ink-heading">
        {t('website.help.questions')}
      </h2>
      <QuestionList questions={questions} groupName="help-questions" />
      <QuestionsStructuredData questions={questions} />
    </section>
  );
}

/**
 * Renders the page.
 *
 * @returns the help centre
 */
export function HelpCentrePage() {
  const { t } = useTranslation();
  const searchTitle = useSearchTitle(t('website.help.eyebrow'), 'help_home');
  const [query, setQuery] = useState('');
  const pages = useWebsiteContent('help_page', helpPageContentSchema);
  const questions = useWebsiteContent('question', questionContentSchema);
  // A country's own legal section ("legal-your-country", MARKETS-1) shows under the privacy
  // notice and the terms, not in the Help list.
  const helpPages = pages.entries.filter((page) => !page.entryKey.startsWith('legal-'));
  const helpQuestions = questions.entries.filter((entry) => entry.content.showOn !== 'home');
  // Step 1: narrow both lists to what matches the search (everything while it is blank).
  const shownPages = matchingHelpPages(helpPages, query);
  const shownQuestions = matchingQuestions(helpQuestions, query);
  const isWaiting = [pages, questions].some((list) => !list.isLoaded && !list.readFailed);
  const isSearching = query.trim() !== '';
  const matchCount = shownPages.length + shownQuestions.length;
  return (
    <>
      {/* SEO-FIX-4: "Help · Accounts, writing, reading and safety · SiteName", as the server. */}
      <title>{searchTitle}</title>
      <HelpHeader query={query} onQueryChange={setQuery} />
      <PageContainer className="flex flex-col gap-12 pt-12 pb-16 lg:gap-14">
        {(pages.readFailed || questions.readFailed) && (
          <Notice tone="error">{t('website.readFailed')}</Notice>
        )}
        {/* Step 2: say how many match, for screen readers and, when nothing does, for everyone. */}
        <p
          role="status"
          className={isSearching && matchCount === 0 ? 'm-0 text-ink-muted' : 'sr-only'}
        >
          {isSearching ? t('website.help.searchResults', { count: matchCount }) : ''}
        </p>
        {/* Grey blocks until both lists are in, so the page is drawn once and stays still (SPEED-2). */}
        {isWaiting ? (
          <PagePlaceholder />
        ) : (
          <>
            <HelpTopicTiles pages={shownPages} />
            <div className="grid items-start gap-12 lg:grid-cols-[minmax(0,1fr)_320px] xl:grid-cols-[minmax(0,1fr)_400px]">
              <PopularQuestions questions={shownQuestions} />
              <div className="flex min-w-0 flex-col gap-6">
                <HelpStillStuck />
                <HelpPlansBox />
              </div>
            </div>
          </>
        )}
      </PageContainer>
    </>
  );
}
