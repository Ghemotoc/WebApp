/**
 * PromptNote: on the new-story screen, the writing prompt the story is being started from
 * (bundle GAPS-12c). It shows when the writer came from the hub's "Write from this prompt"
 * (/write/new?prompt=<ID>), so the prompt stays in sight while they name the story.
 *
 * Who shows it: NewStoryPage. What it calls: useHubPrompts, the same list the hub card reads.
 * An ID that isn't one of the started prompts shows nothing.
 */
import { useSearchParams } from 'react-router';

import { promptIdFrom } from '../api/hubPrompts';
import { useHubPrompts } from '../hooks/useHubPrompts';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * Renders the note.
 *
 * @returns the prompt in the reader's language under a small label, or nothing
 */
export function PromptNote() {
  const { t } = useHubTranslation();
  const [searchParams] = useSearchParams();
  const { prompts, campaign } = useHubPrompts();
  // Step 1: the ID from the address, checked before it is used.
  const promptId = promptIdFrom(searchParams.get('prompt'));
  // Step 2: only a prompt the hub shows, weekly or campaign, has words to show here.
  const shown = campaign === null ? prompts : [...prompts, campaign];
  const prompt = shown.find((candidate) => candidate.promptId === promptId);
  if (prompt === undefined) return null;
  return (
    <div className="flex max-w-[640px] flex-col gap-2 rounded-card bg-tint p-4">
      <p className="eyebrow m-0">{t('hub.prompt.writingFrom')}</p>
      <p lang={prompt.wordsLanguage} className="m-0 type-long leading-normal break-words text-ink">
        {prompt.words}
      </p>
    </div>
  );
}
