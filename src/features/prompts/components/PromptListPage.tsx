/**
 * PromptListPage: the prompts of one kind ("/prompts/poems") or of one topic
 * ("/prompts/poems/nature") (S1-E11-129; the drawing prompts-topic.html).
 *
 * 24 prompts show at first. Every prompt of a topic is on the page from the start, and "Show more"
 * brings the next 24 into view, so search engines read them all at one address (SEO, 31 Dec 2026).
 * A kind has no "Show more", because each of its prompts is on its topic's page.
 * Who calls it: PromptsRoute. What it calls: useLibraryList → prompt_library_list().
 */
import { useEffect, useRef, useState } from 'react';
import { Link, Navigate } from 'react-router';

import { PageState } from '@/app/shell/PageState';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { PageContainer } from '@/components/ui/PageContainer';
import { promptListPath, promptListWords, promptsPath, type WritingKind } from '@/lib/promptLibrary';
import { cn } from '@/lib/utils';

import type { LibraryList, LibraryPrompt } from '../api/promptLibrary';
import { useLibraryList } from '../hooks/usePromptLibrary';
import { usePromptsLinks } from '../hooks/usePromptsLinks';
import { kindTints } from '../lib/kindTints';
import { usePromptsSay, usePromptsTranslation } from '../registerPromptsTranslations';

import { PromptsClosing } from './PromptsClosing';
import { PromptTile } from './PromptTile';
import { TopicLinks } from './TopicLinks';

/** How many prompts show at first and with each press. */
const promptsAtOnce = 24;

/** Which list the page shows. */
interface ListPlace {
  kind: WritingKind;
  topic: string | null;
}

/**
 * The prompts, 24 at first. "Show more" moves the focus to the first new one.
 *
 * @returns the cards and the button
 */
function PromptGrid({ prompts }: { prompts: LibraryPrompt[] }) {
  const { t } = usePromptsTranslation();
  const [shownCount, setShownCount] = useState(promptsAtOnce);
  const firstNewRef = useRef<HTMLLIElement>(null);
  useEffect(() => {
    if (shownCount > promptsAtOnce) firstNewRef.current?.focus();
  }, [shownCount]);
  return (
    <>
      <ul className="m-0 mt-6 grid list-none grid-cols-[minmax(0,1fr)] gap-2 p-0 min-[600px]:grid-cols-2 min-[600px]:gap-4 lg:grid-cols-3">
        {prompts.map((prompt, position) => (
          <li
            key={prompt.prompt_id}
            ref={position === shownCount - promptsAtOnce ? firstNewRef : undefined}
            tabIndex={-1}
            hidden={position >= shownCount}
            className="min-w-0 rounded-card"
          >
            <PromptTile prompt={prompt} level={2} startsOpen={position === 0} />
          </li>
        ))}
      </ul>
      {prompts.length > shownCount && (
        <div className="mt-6 mb-2 flex flex-wrap items-center gap-x-4 gap-y-2">
          <button
            type="button"
            onClick={() => setShownCount(shownCount + promptsAtOnce)}
            className={buttonClassName({ variant: 'secondary' })}
          >
            {t('topic.showMore')}
          </button>
          <span className="type-meta text-on-card">
            {t('topic.shown', { shown: shownCount, total: prompts.length })}
          </span>
        </div>
      )}
    </>
  );
}

/**
 * The page once its prompts are here.
 *
 * @returns the way back, the box with the prompts and the last band
 */
function ListBody({ list, place }: { list: LibraryList; place: ListPlace }) {
  const { t } = usePromptsTranslation();
  const linkTo = usePromptsLinks();
  const head = promptListWords(usePromptsSay(), { ...place, total: list.total });
  return (
    <PageContainer className="flex flex-col gap-4 pt-6 pb-16">
      <title>{head.title}</title>
      <p className="m-0">
        <Link to={linkTo(promptsPath)} className="font-semibold text-link">
          {t('topic.back')}
        </Link>
      </p>
      <div className={cn('rounded-card px-4 py-6 min-[600px]:p-10', kindTints[place.kind])}>
        <h1 className="m-0 type-h2 wrap-break-word hyphens-auto text-on-card min-[375px]:type-title sm:type-display">
          {head.heading}
        </h1>
        <p className="m-0 mt-2 mb-4 type-lead text-on-card">{t('topic.line')}</p>
        <TopicLinks kind={place.kind} current={place.topic} topics={list.topics} />
        <PromptGrid prompts={list.prompts} />
      </div>
      <div className="mt-8 sm:mt-14">
        <PromptsClosing kind={place.kind} />
      </div>
    </PageContainer>
  );
}

/**
 * Renders the page, or what stands in its place.
 *
 * @param props.place - the kind, and the topic or null
 * @returns the page, a wait or an error; a topic without prompts leads to its kind, and a kind
 *   without prompts says "This page isn't here"
 */
export function PromptListPage({ place }: { place: ListPlace }) {
  const linkTo = usePromptsLinks();
  const { data, isError } = useLibraryList(place);
  if (data === null && place.topic !== null) {
    return <Navigate replace to={linkTo(promptListPath(place.kind))} />;
  }
  if (isError || data === undefined || data === null) {
    return <PageState isError={isError} isMissing={data === null} />;
  }
  return <ListBody list={data} place={place} />;
}
