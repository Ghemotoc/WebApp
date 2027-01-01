/**
 * PromptTile: one prompt on a white card: its name, its words, "Start a story" and, once somebody
 * wrote from it, the way to what they wrote (S1-E11-129; notes for the builder, 31 Dec 2026, 6b).
 *
 * Under 600 px the card is a row with the name that opens.
 * Who shows it: KindBand and PromptListPage. What it calls: PhoneFold, StartPromptLink and
 * readWordsOf.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { PhoneFold } from '@/components/ui/PhoneFold';
import { onePromptPath } from '@/lib/promptLibrary';

import type { LibraryPrompt } from '../api/promptLibrary';
import { usePromptsLinks } from '../hooks/usePromptsLinks';
import { readWordsOf } from '../lib/readWords';
import { usePromptsTranslation } from '../registerPromptsTranslations';

import { StartPromptLink } from './StartPromptLink';

/**
 * "Read 3 stories", or nothing while nobody has written from the prompt.
 *
 * @returns the link to the prompt's own page
 */
function ReadLink({ prompt }: { prompt: LibraryPrompt }) {
  const { t } = usePromptsTranslation();
  const linkTo = usePromptsLinks();
  const words = readWordsOf(prompt.written);
  if (words === null) return null;
  return (
    <Link
      to={linkTo(onePromptPath(prompt.address))}
      className={buttonClassName({ variant: 'text' })}
    >
      <span>
        {words.kind === 'mixed' ? t('read.mixed') : t(`read.${words.kind}`, { count: words.count })}
        <span className="sr-only"> {t('band.fromPrompt', { title: prompt.name })}</span>
      </span>
    </Link>
  );
}

/** What the card needs. */
interface PromptTileProps {
  prompt: LibraryPrompt;
  /** The level of its name: 3 under a kind's heading, 2 on a page of its own. */
  level: 2 | 3;
  /** On a phone, whether the row starts open. */
  startsOpen?: boolean;
}

/**
 * Renders the card.
 *
 * @returns the card
 */
export function PromptTile({ prompt, level, startsOpen = false }: PromptTileProps) {
  return (
    <PhoneFold
      level={level}
      heading={prompt.name}
      headingLanguage={prompt.words_language}
      startsOpen={startsOpen}
      className="h-full rounded-card bg-surface-inner px-4 min-[600px]:flex min-[600px]:flex-col min-[600px]:p-6"
    >
      <p
        lang={prompt.words_language}
        className="m-0 type-body text-ink min-[600px]:mt-2 min-[600px]:type-long"
      >
        {prompt.words}
      </p>
      <div className="mt-auto flex flex-wrap items-center gap-x-6 pt-2 pb-2 min-[600px]:pb-0">
        <StartPromptLink prompt={prompt} look="line" />
        <ReadLink prompt={prompt} />
      </div>
    </PhoneFold>
  );
}
