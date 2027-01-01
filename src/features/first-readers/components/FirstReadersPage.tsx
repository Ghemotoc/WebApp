/**
 * FirstReadersPage: /write/s/:storySlug/c/:chapterCode/first-readers, "Share with a few people
 * first" (story S1-E3-24; Robert, 28 Dec 2026; boards D21 and D21b by Sasha).
 *
 * A writer shows a draft chapter to up to five people before it is published, and they answer three
 * questions. The page has two states: choosing (StartSharing) and shared (SharedChapter), with
 * "How it works" beside them. It exists only while the `first_readers` switch is on; until then the
 * database answers nothing and the page says there is no such chapter.
 * Who shows it: the router; "Share with a few people first" in the publish window leads here.
 * What it calls: useFirstReaders, useMyNames (the writer's username) and useMyStories (whether the
 * story is a book of poems).
 */
import { useRef } from 'react';
import { Link, useParams } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';
import { WritingBreadcrumb } from '@/features/writing/components/WritingBreadcrumb';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import {
  chapterPhrase,
  chapterUnitOf,
  unitContext,
  type ChapterPhraseKeys,
  type ChapterUnit,
} from '@/lib/chapter-kinds';
import { formatLocalDate } from '@/lib/local-time';

import type { FirstReadersPageData } from '../api/firstReaders';
import { useFirstReaders } from '../hooks/useFirstReaders';
import { useProblemText } from '../hooks/useProblemText';
import { asSentence } from '../lib/asSentence';
import { useFirstReadersTranslation } from '../registerFirstReadersTranslations';

import { HowItWorks } from './HowItWorks';
import { SharedChapter } from './SharedChapter';
import { StartSharing, type SharingProps } from './StartSharing';

/**
 * The page's own sentences: heading, lead and the lines of "How it works", for its state.
 *
 * @param page - the loaded page
 * @param unit - "poem" in a book of poems
 * @param writerHandle - the writer's username
 * @returns the sentences in the interface language
 */
function usePageWords(page: FirstReadersPageData, unit: ChapterUnit, writerHandle: string) {
  const { t, i18n } = useFirstReadersTranslation();
  const poem = unitContext(unit);
  const phrase = (keys: ChapterPhraseKeys) =>
    asSentence(chapterPhrase(t, page.chapter.place, keys, { limit: page.limit, ...poem }));
  if (page.sharedAt === null) {
    return {
      heading: t('start.heading'),
      lead: phrase({ numbered: 'start.leadNumbered', named: 'start.leadNamed' }),
      how: [
        t('how.fixedCopy', poem),
        t('how.noPictures'),
        t('how.rating', poem),
        t('how.apart'),
        t('how.onlyWriter', { handle: writerHandle }),
        t('how.canStop', poem),
      ],
    };
  }
  const day = formatLocalDate(new Date(page.sharedAt), i18n.language);
  const asItWas = t('shared.asItWas', { day, ...poem });
  return {
    heading: phrase({ numbered: 'shared.headingNumbered', named: 'shared.headingNamed' }),
    lead: page.hasChanged ? `${asItWas} ${t('shared.hasChanged')}` : asItWas,
    how: [
      phrase({ numbered: 'how.publishingNumbered', named: 'how.publishingNamed' }),
      t('how.onlyAnswers', poem),
      t('how.rating', poem),
      t('how.removedReader', poem),
    ],
  };
}

/** The main column: the shared chapter, the form, or why this chapter can't be shared. */
function PageState(props: SharingProps) {
  const { page, unit } = props;
  const { t } = useFirstReadersTranslation();
  const problemText = useProblemText();
  if (page.sharedAt !== null) return <SharedChapter key={page.sharedAt} {...props} />;
  if (page.problem === null) return <StartSharing {...props} />;
  return (
    <div className="flex flex-col items-start gap-6">
      <Notice tone="info">{problemText({ failure: page.problem, handle: null })}</Notice>
      <Link
        to={`/write/s/${page.story.slug}/c/${page.chapter.code}`}
        className={buttonClassName({ variant: 'secondary' })}
      >
        {t('page.back', unitContext(unit))}
      </Link>
    </div>
  );
}

/** The page once its chapter is there. */
function FirstReadersBody({
  page,
  state,
}: {
  page: FirstReadersPageData;
  state: ReturnType<typeof useFirstReaders>;
}) {
  const { t } = useFirstReadersTranslation();
  const { names } = useMyNames();
  const { stories } = useMyStories();
  const headingRef = useRef<HTMLHeadingElement>(null);
  const story = stories.find((one) => one.slug === page.story.slug);
  const unit = chapterUnitOf(story?.categorySlug ?? '');
  const writerHandle = names?.handle ?? '';
  const words = usePageWords(page, unit, writerHandle);
  const shared = { page, state, unit, onDone: () => headingRef.current?.focus() };
  return (
    <>
      <title>{t('page.documentTitle', { story: page.story.title })}</title>
      <header className="flex flex-col gap-3">
        <WritingBreadcrumb
          crumbs={[
            { label: t('page.writing'), to: '/write' },
            {
              label: page.story.title,
              to: `/write/s/${page.story.slug}/chapters`,
              lang: story?.languageCode,
            },
            { label: t('page.name') },
          ]}
        />
        <h1 ref={headingRef} tabIndex={-1} className="page-title">
          {words.heading}
        </h1>
        <p className="m-0 type-lead text-ink">{words.lead}</p>
      </header>
      <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <PageState {...shared} writerHandle={writerHandle} />
        <HowItWorks lines={words.how} />
      </div>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the page, a wait, a plain message, or the log-in page for a visitor
 */
export function FirstReadersPage() {
  const { t } = useFirstReadersTranslation();
  const { chapterCode = '' } = useParams();
  const state = useFirstReaders(chapterCode);
  if (!state.isKnown) return <PagePlaceholder shape="people" />;
  if (!state.isSignedIn) return <SignInRedirect />;
  return (
    <PageContainer className="tmc-rise flex flex-col gap-10 pt-6 pb-16 lg:pt-12 lg:pb-20">
      {state.loadFailed && <Notice tone="error">{t('problems.failed')}</Notice>}
      {!state.loadFailed && state.page === null && (
        <Notice tone="error">{t('page.notFound')}</Notice>
      )}
      {state.page !== null && <FirstReadersBody page={state.page} state={state} />}
    </PageContainer>
  );
}
