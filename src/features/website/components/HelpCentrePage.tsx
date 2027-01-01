/**
 * HelpCentrePage: /help, the help pages in six groups and the questions marked for Help (story
 * S1-E11-12 criteria 2, 8 and 9; the look of S1-E20-04, board R3-HelpRows).
 *
 * Top to bottom: the shared lilac band (PageHeader, S1-E20-01) with the title, the search field and
 * the yellow note with three pages, the six groups with a row for each page, then Popular questions
 * beside the "Still stuck?" box. The plans have a row of their own in "Start here". The search
 * narrows the groups and the questions in the browser once the visitor presses Search or Enter (helpSearch; S1-E5-28, Robert,
 * 25 Dec 2026), and emptying the field brings every one back; a line read by screen readers says
 * how many match. The pages and questions are the published CMS content for the visitor's market
 * and language; the page's own title, labels and the "Still stuck?" links are interface text. One
 * h1, real headings, the content's `lang`. The questions carry FAQPage data for search engines.
 * Who shows it: the router for "/help". What it calls: useWebsiteContent for help pages and
 * questions, matchingHelpPages and matchingQuestions, HelpNote, HelpGroups, QuestionList,
 * QuestionsStructuredData and HelpStillStuck.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageHeader } from '@/components/ui/PageHeader';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { SearchInput } from '@/components/ui/SearchInput';
import { useSearchTitle } from '@/lib/useSearchTitle';
import {
  helpPageContentSchema,
  questionContentSchema,
  type HelpPageContent,
  type QuestionContent,
} from '@/schemas/websiteContent';

import { useWebsiteContent, type ParsedEntry } from '../hooks/useWebsiteContent';
import { inHelpOrder, pagesInNote } from '../lib/helpOrder';
import { matchingHelpPages, matchingQuestions } from '../lib/helpSearch';

import { HelpGroups } from './HelpGroups';
import { HelpNote } from './HelpNote';
import { HelpStillStuck } from './HelpStillStuck';
import { QuestionList } from './QuestionList';
import { QuestionsStructuredData } from './QuestionsStructuredData';

/** What the band needs. */
interface HelpHeaderProps {
  /** The live help pages; the band shows the three that staff put in the note. */
  pages: ParsedEntry<HelpPageContent>[];
  /** Called with the words to search for, or '' to bring the whole page back. */
  onSearch: (words: string) => void;
}

/**
 * The lilac band with the title, the search field and Search, and the note at the right (S1-E20-01
 * and S1-E20-04, board R3-HelpRows).
 *
 * @param props.pages - the live help pages
 * @param props.onSearch - called with the words when the visitor presses Search or Enter, and with
 * '' as soon as the field is empty, so the whole page comes back
 * @returns the page header
 */
function HelpHeader({ pages, onSearch }: HelpHeaderProps) {
  const { t } = useTranslation();
  const [typed, setTyped] = useState('');
  const notePages = pagesInNote(pages);

  /** Keeps what is typed; only an empty field changes the page before Search is pressed. */
  function handleTyping(words: string) {
    setTyped(words);
    if (words.trim() === '') onSearch('');
  }

  /** Searches for the words in the field. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    onSearch(typed);
  }

  return (
    <PageHeader
      kind="band"
      title={t('website.help.heading')}
      card={notePages.length === 0 ? undefined : <HelpNote pages={notePages} />}
    >
      {/* role="search" names the landmark; the search runs on this page, so the form is never sent
          anywhere. */}
      <form
        role="search"
        className="flex w-full max-w-[640px] items-center gap-3 max-sm:flex-col max-sm:items-start"
        onSubmit={handleSubmit}
      >
        <div className="min-w-0 flex-1 max-sm:w-full">
          <SearchInput
            id="help-search"
            enterKeyHint="search"
            label={t('website.help.searchLabel')}
            placeholder={t('website.help.searchPlaceholder')}
            value={typed}
            onChange={(event) => handleTyping(event.target.value)}
          />
        </div>
        <Button type="submit" variant="secondary">
          {t('nav.search')}
        </Button>
      </form>
    </PageHeader>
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
  const helpPages = inHelpOrder(
    pages.entries.filter((page) => !page.entryKey.startsWith('legal-')),
  );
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
      <HelpHeader pages={helpPages} onSearch={setQuery} />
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
            <HelpGroups pages={shownPages} />
            <div className="grid items-start gap-12 lg:grid-cols-[minmax(0,1fr)_320px] xl:grid-cols-[minmax(0,1fr)_400px]">
              <PopularQuestions questions={shownQuestions} />
              <HelpStillStuck />
            </div>
          </>
        )}
      </PageContainer>
    </>
  );
}
