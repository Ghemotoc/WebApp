/**
 * PromptCard: the paper card at the top of /prompts with one random prompt (S1-E11-129; the drawing
 * Robert approved on 31 Dec 2026, 23:37 UTC).
 *
 * It is the home page's passage card: story paper, the raspberry bookmark and a large pale quotation
 * mark. The first prompt arrives with the page. "Surprise me" swaps it in place: no reload, no new
 * address, a short fade and a line for screen readers. "Help me pick", further down the page, turns
 * the card into two questions.
 * Who shows it: PromptLibraryPage. What it calls: PaperCard, PromptHelper and StartPromptLink.
 */
import { useEffect, useRef } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { LoadFailedLine } from '@/components/ui/LoadFailedLine';
import { PaperCard } from '@/components/ui/PaperCard';
import type { TopicCounts } from '@/lib/promptLibrary';

import type { LibraryPrompt } from '../api/promptLibrary';
import type { PromptPicker } from '../hooks/usePromptPicker';
import { usePromptsTranslation } from '../registerPromptsTranslations';

import { PromptHelper } from './PromptHelper';
import { StartPromptLink } from './StartPromptLink';

/** What the card needs. */
interface PromptCardProps {
  picker: PromptPicker;
  topics: TopicCounts;
}

/**
 * The prompt's name and words. Its key starts the fade for a new prompt.
 *
 * @returns the words on the card
 */
function PromptOnCard({ prompt }: { prompt: LibraryPrompt }) {
  return (
    <div
      lang={prompt.words_language}
      className="pt-8 transition-opacity duration-150 motion-reduce:transition-none sm:pt-12 starting:opacity-0"
    >
      <h2 className="m-0 type-h2 wrap-break-word hyphens-auto text-ink-heading sm:type-title">
        {prompt.name}
      </h2>
      <p className="m-0 mt-2 type-body text-ink-heading sm:mt-4 sm:type-long">{prompt.words}</p>
    </div>
  );
}

/**
 * The buttons under the prompt: start from it, another one and, after the questions, again.
 *
 * @returns the row
 */
function CardButtons({ picker }: { picker: PromptPicker }) {
  const { t } = usePromptsTranslation();
  return (
    <div className="mt-5 flex flex-wrap items-center justify-center gap-x-6 gap-y-1 sm:mt-8">
      <StartPromptLink prompt={picker.prompt} look="quiet" />
      <button
        type="button"
        onClick={picker.surprise}
        className={buttonClassName({ variant: 'text' })}
      >
        <ActionIcon name="shuffle" size={20} className="shrink-0" />
        {t('surprise')}
      </button>
      {picker.hasAnswers && (
        <button type="button" onClick={picker.start} className={buttonClassName({ variant: 'text' })}>
          {t('helper.again')}
        </button>
      )}
    </div>
  );
}

/**
 * The prompt with its buttons. After the two questions it takes the focus, because the button that
 * was pressed is gone.
 *
 * @returns the card's first face
 */
function PromptFace({ picker }: { picker: PromptPicker }) {
  const { t } = usePromptsTranslation();
  const faceRef = useRef<HTMLDivElement>(null);
  const takesFocus = picker.hasAnswers;
  useEffect(() => {
    if (takesFocus) faceRef.current?.focus({ preventScroll: true });
  }, [takesFocus]);
  return (
    <div ref={faceRef} tabIndex={-1} className="outline-none">
      <PromptOnCard key={picker.prompt.number} prompt={picker.prompt} />
      {/* Read out after a press only: on arrival the page is read from its heading. */}
      <p aria-live="polite" className="sr-only">
        {picker.isNew && t('card.announced', { name: picker.prompt.name })}
      </p>
      <CardButtons picker={picker} />
      {picker.isError && <LoadFailedLine />}
    </div>
  );
}

/**
 * Renders the card.
 *
 * @returns the card with a prompt or a question
 */
export function PromptCard({ picker, topics }: PromptCardProps) {
  const { t } = usePromptsTranslation();
  return (
    <PaperCard
      label={t('card.label')}
      mark={picker.step === 'prompt' ? '“' : null}
      className="self-center"
    >
      <div className="relative">
        {picker.step === 'prompt' ? (
          <PromptFace picker={picker} />
        ) : (
          <PromptHelper picker={picker} topics={topics} />
        )}
      </div>
    </PaperCard>
  );
}
