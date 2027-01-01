/**
 * OnePromptPage: one prompt and what people wrote from it, at "/prompts/the-quiet-dragon-2"
 * (S1-E11-129; Robert, 31 Dec 2026, 23:39 UTC: a story from a prompt "should somehow link back to it
 * so they are all part of the same database in a way"; the drawings prompt-one and prompt-one-empty).
 *
 * The number finds the prompt. When the name in the address is an older one, the page moves to the
 * right address. A prompt that was taken out keeps its page for its stories, without the button.
 * Who calls it: PromptsRoute. What it calls: useOnePrompt → library_prompt_page(), which gives only
 * the stories this reader may see.
 */
import { useEffect } from 'react';
import { Link, Navigate, useNavigate } from 'react-router';

import { PageState } from '@/app/shell/PageState';
import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { chipClassName } from '@/components/ui/chipStyles';
import { LoadFailedLine } from '@/components/ui/LoadFailedLine';
import { PageContainer } from '@/components/ui/PageContainer';
import { PaperCard } from '@/components/ui/PaperCard';
import { Shelf } from '@/components/ui/Shelf';
import { promptShelfItems } from '@/features/hub/lib/promptShelfItems';
import {
  kindHeading,
  onePromptPath,
  onePromptWords,
  promptListPath,
  promptsPath,
} from '@/lib/promptLibrary';

import type { LibraryPrompt, OneLibraryPrompt } from '../api/promptLibrary';
import { useOnePrompt, useRandomPrompt } from '../hooks/usePromptLibrary';
import { usePromptsLinks } from '../hooks/usePromptsLinks';
import { usePromptsSay, usePromptsTranslation } from '../registerPromptsTranslations';

import { StartPromptLink } from './StartPromptLink';

/**
 * "Surprise me": opens the page of another prompt.
 *
 * @param props.butNot - the number of the prompt on show
 * @returns the button, and a line when no prompt came
 */
function OtherPromptButton({ butNot }: { butNot: number }) {
  const { t } = usePromptsTranslation();
  const linkTo = usePromptsLinks();
  const navigate = useNavigate();
  const random = useRandomPrompt();
  const nextPath = random.data ? linkTo(onePromptPath(random.data.address)) : null;
  useEffect(() => {
    if (nextPath !== null) void navigate(nextPath);
  }, [nextPath, navigate]);
  return (
    <>
      <button
        type="button"
        onClick={() => random.mutate({ kind: null, topic: null, butNot })}
        className={buttonClassName({ variant: 'text' })}
      >
        <ActionIcon name="shuffle" size={20} className="shrink-0" />
        {t('surprise')}
      </button>
      {random.isError && <LoadFailedLine />}
    </>
  );
}

/**
 * The paper card with the prompt, in a yellow frame.
 *
 * @returns the page's header
 */
function PromptHeader({ page }: { page: OneLibraryPrompt }) {
  const { t } = usePromptsTranslation();
  const { prompt } = page;
  const head = onePromptWords(usePromptsSay(), prompt);
  return (
    <header className="rounded-card bg-card-yellow p-4 sm:p-10">
      <title>{head.title}</title>
      <PaperCard label={t('card.label')} mark="“" className="sm:px-16 sm:pb-14">
        <div className="relative pt-8 sm:pt-12">
          <div lang={prompt.words_language}>
            <h1 className="m-0 type-h2 wrap-break-word hyphens-auto text-ink-heading min-[375px]:type-title sm:type-display">
              {head.heading}
            </h1>
            <p className="m-0 mt-4 max-w-[62ch] type-reading text-ink-heading">{prompt.words}</p>
          </div>
          <div className="mt-6 flex flex-wrap items-center gap-x-6 gap-y-2 sm:mt-8">
            {page.is_listed && <StartPromptLink prompt={prompt} look="main" />}
            <OtherPromptButton butNot={prompt.number} />
          </div>
        </div>
      </PaperCard>
    </header>
  );
}

/**
 * The stories from the prompt, or the line that invites the first writer.
 *
 * @returns the row of covers or the gray box
 */
function PromptStoriesRow({ page }: { page: OneLibraryPrompt }) {
  const { t } = usePromptsTranslation();
  const title = t('one.written');
  if (page.stories.length > 0) {
    return <Shelf title={title} items={promptShelfItems(page.stories)} totalCount={page.total} />;
  }
  return (
    <section aria-labelledby="prompt-stories">
      <h2 id="prompt-stories" className="m-0 type-heading text-ink-heading sm:type-h2">
        {title}
      </h2>
      <p className="m-0 mt-4 max-w-none rounded-card bg-surface px-4 py-6 type-lead text-ink-heading sm:p-10">
        {t('one.empty')}
      </p>
    </section>
  );
}

/**
 * "More prompts like this": its topic and its kind.
 *
 * @returns the section with two links
 */
function MoreLikeThis({ prompt }: { prompt: LibraryPrompt }) {
  const { t } = usePromptsTranslation();
  const say = usePromptsSay();
  const linkTo = usePromptsLinks();
  const { writing_kind: kind, topic } = prompt;
  return (
    <section aria-labelledby="prompt-more">
      <h2 id="prompt-more" className="m-0 type-heading text-ink-heading sm:type-h2">
        {t('one.moreLike')}
      </h2>
      <div className="mt-4 flex flex-wrap gap-2">
        <Link to={linkTo(promptListPath(kind, topic))} className={chipClassName(false)}>
          <span className="min-w-0 truncate py-1">{say(`topics.${kind}.${topic}.label`)}</span>
        </Link>
        <Link to={linkTo(promptListPath(kind))} className={chipClassName(false)}>
          <span className="min-w-0 truncate py-1">{kindHeading(say, kind)}</span>
        </Link>
      </div>
    </section>
  );
}

/**
 * Renders the page, or what stands in its place.
 *
 * @param props.number - the prompt's number
 * @param props.address - the name and number as they stand in the address
 * @returns the page, a wait, an error or "This page isn't here"
 */
export function OnePromptPage({ number, address }: { number: number; address: string }) {
  const { t } = usePromptsTranslation();
  const linkTo = usePromptsLinks();
  const { data, isError } = useOnePrompt(number);
  if (isError || data === undefined || data === null) {
    return <PageState isError={isError} isMissing={data === null} />;
  }
  if (data.prompt.address !== address) {
    return <Navigate replace to={linkTo(onePromptPath(data.prompt.address))} />;
  }
  return (
    <PageContainer className="flex flex-col gap-4 pt-6 pb-16">
      <p className="m-0">
        <Link to={linkTo(promptsPath)} className="font-semibold text-link">
          {t('topic.back')}
        </Link>
      </p>
      <PromptHeader page={data} />
      <div className="mt-8 flex flex-col gap-10 sm:mt-10 sm:gap-14">
        <PromptStoriesRow page={data} />
        <MoreLikeThis prompt={data.prompt} />
      </div>
    </PageContainer>
  );
}
