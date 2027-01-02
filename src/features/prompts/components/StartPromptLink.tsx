/**
 * StartPromptLink: "Start a story", "Start a poem" or "Start a play" from a prompt (S1-E11-129).
 *
 * A member lands on the new-story screen with the prompt in sight. A visitor signs up or logs in
 * first and lands on the same screen with the same prompt.
 * Who shows it: PromptCard, PromptTile and OnePromptPage. What it calls: useSession and
 * promptWritePath().
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { useSession } from '@/features/auth/hooks/useSession';
import { promptWritePath } from '@/features/hub/lib/promptAddresses';
import { genreOfPromptTopic } from '@/lib/promptLibrary';

import type { LibraryPrompt } from '../api/promptLibrary';
import { usePromptsTranslation } from '../registerPromptsTranslations';

/** The three looks: the page's one main button, a quiet button, or a line of text on a tile. */
const looks = {
  main: buttonClassName(),
  quiet: buttonClassName({ variant: 'secondary' }, 'w-full min-[600px]:w-auto'),
  line: 'inline-flex min-h-11 items-center font-semibold text-ink-heading underline decoration-1 underline-offset-[3px] hover:decoration-2',
} as const;

/** What the link needs. */
interface StartPromptLinkProps {
  prompt: Pick<LibraryPrompt, 'prompt_id' | 'name' | 'words_language' | 'writing_kind' | 'topic'>;
  look: keyof typeof looks;
}

/**
 * Renders the link. Its name for a screen reader ends with the prompt's, because a page has many.
 *
 * @returns the link
 */
export function StartPromptLink({ prompt, look }: StartPromptLinkProps) {
  const { t } = usePromptsTranslation();
  const { userId } = useSession();
  return (
    <Link
      to={promptWritePath(prompt.prompt_id, userId !== null, genreOfPromptTopic(prompt.topic))}
      // The page behind it is for members, so search engines don't follow it.
      rel="nofollow"
      className={looks[look]}
    >
      <span>
        {t(`start.${prompt.writing_kind}`)}
        <span className="sr-only"> {t('band.fromPrompt', { title: prompt.name })}</span>
      </span>
    </Link>
  );
}
