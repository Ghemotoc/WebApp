/**
 * PromptLibraryPage: /prompts, the library of writing prompts for stories, poems and plays
 * (S1-E11-129; the drawing Robert approved on 31 Dec 2026, 23:37 UTC).
 *
 * From the top: the title beside a card with a random prompt, the prompt of this week, "Find a
 * prompt", five prompts of each kind, three ways on, the questions and the last band. Anybody may
 * read it, and nothing about what they look at is kept.
 * While the library has no prompt in the page's language, the page of the weekly prompts stands here
 * as before, and so does a link to one of them ("/prompts#<ID>").
 * Who calls it: PromptsRoute. What it calls: useLibraryPage → prompt_library_page().
 */
import { useRef } from 'react';
import { Navigate, useLocation } from 'react-router';

import { PageState } from '@/app/shell/PageState';
import { PageContainer } from '@/components/ui/PageContainer';
import { earlierPromptsPath, promptsMainWords, writingKinds } from '@/lib/promptLibrary';

import type { LibraryPage } from '../api/promptLibrary';
import { useLibraryPage } from '../hooks/usePromptLibrary';
import { usePromptPicker, type PromptPicker } from '../hooks/usePromptPicker';
import { usePromptsLinks } from '../hooks/usePromptsLinks';
import { usePromptsSay, usePromptsTranslation } from '../registerPromptsTranslations';

import { EarlierPrompts } from './EarlierPrompts';
import { FindPrompt } from './FindPrompt';
import { KindBand } from './KindBand';
import { MoreToTry } from './MoreToTry';
import { PromptCard } from './PromptCard';
import { PromptQuestions } from './PromptQuestions';
import { PromptsClosing } from './PromptsClosing';
import { WeekBand } from './WeekBand';

/**
 * The title and one line, beside the card.
 *
 * @returns the page's header
 */
function LibraryHero({ page, picker }: { page: LibraryPage; picker: PromptPicker }) {
  const { t } = usePromptsTranslation();
  const head = promptsMainWords(usePromptsSay());
  return (
    <header className="grid grid-cols-[minmax(0,1fr)] gap-5 rounded-card bg-card-yellow px-4 py-6 sm:gap-8 sm:p-10 lg:grid-cols-2 lg:gap-14 lg:p-16">
      <title>{head.title}</title>
      <div className="flex min-w-0 flex-col gap-4 self-center">
        <h1 className="m-0 type-h2 wrap-break-word hyphens-auto text-on-card min-[375px]:type-title sm:type-display-2">
          {head.heading}
        </h1>
        <p className="m-0 type-lead text-on-card">{t('main.intro')}</p>
      </div>
      <PromptCard picker={picker} topics={page.topics} />
    </header>
  );
}

/**
 * The page once its prompts are here.
 *
 * @returns the page
 */
function LibraryBody({ page }: { page: LibraryPage }) {
  const picker = usePromptPicker(page.card);
  const topRef = useRef<HTMLDivElement>(null);
  const kinds = writingKinds.filter((kind) => (page.kinds[kind] ?? []).length > 0);
  /** Opens the questions, which stand in the card at the top, and brings the card into view. */
  const openHelper = () => {
    picker.start();
    topRef.current?.scrollIntoView();
  };
  return (
    <PageContainer className="flex flex-col gap-4 pt-4 pb-16 sm:gap-6 sm:pt-6">
      <div ref={topRef} className="scroll-mt-20">
        <LibraryHero page={page} picker={picker} />
      </div>
      {page.week !== null && <WeekBand week={page.week} />}
      <div className="mt-8 flex flex-col gap-2 min-[600px]:gap-6 sm:mt-14">
        <FindPrompt kinds={kinds} onHelp={openHelper} />
        {kinds.map((kind, position) => (
          <KindBand
            key={kind}
            kind={kind}
            prompts={page.kinds[kind] ?? []}
            startsOpen={position === 0}
          />
        ))}
      </div>
      <div className="mt-8 flex flex-col gap-12 sm:mt-14 sm:gap-20">
        <MoreToTry />
        <PromptQuestions />
        <PromptsClosing kind="story" />
      </div>
    </PageContainer>
  );
}

/**
 * Renders the page, or what stands in its place.
 *
 * @returns the library, the weekly prompts while the language has none, a wait or an error
 */
export function PromptLibraryPage() {
  const { data, isError } = useLibraryPage();
  const { hash } = useLocation();
  const linkTo = usePromptsLinks();
  if (data === null) return <EarlierPrompts />;
  if (isError || data === undefined) return <PageState isError={isError} isMissing={false} />;
  // A link to one weekly prompt, from before the library stood here.
  if (hash !== '') return <Navigate replace to={`${linkTo(earlierPromptsPath)}${hash}`} />;
  return <LibraryBody page={data} />;
}
