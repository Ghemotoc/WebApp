/**
 * FindPrompt: "Find a prompt" on /prompts: a link to each kind of writing, and "Help me pick", which
 * turns the card at the top into two questions (S1-E11-129).
 *
 * Who shows it: PromptLibraryPage. What it calls: nothing; the page opens the questions.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { chipClassName } from '@/components/ui/chipStyles';
import { promptListPath, type WritingKind } from '@/lib/promptLibrary';

import { usePromptsLinks } from '../hooks/usePromptsLinks';
import { usePromptsTranslation } from '../registerPromptsTranslations';

/**
 * Renders the box.
 *
 * @param props.kinds - the kinds that have prompts in the page's language
 * @param props.onHelp - opens the questions on the card
 * @returns the section
 */
export function FindPrompt({ kinds, onHelp }: { kinds: WritingKind[]; onHelp: () => void }) {
  const { t } = usePromptsTranslation();
  const linkTo = usePromptsLinks();
  return (
    <section aria-labelledby="prompts-find" className="rounded-card bg-surface px-4 py-5 sm:p-10">
      <h2 id="prompts-find" className="m-0 type-heading text-ink-heading sm:type-title">
        {t('find.title')}
      </h2>
      <p id="prompts-find-question" className="m-0 mt-3 type-label text-ink-heading sm:mt-6">
        {t('find.question')}
      </p>
      <nav aria-labelledby="prompts-find-question" className="mt-3 flex flex-wrap gap-2">
        {kinds.map((kind) => (
          <Link key={kind} to={linkTo(promptListPath(kind))} className={chipClassName(false)}>
            {t(`find.${kind}`)}
          </Link>
        ))}
      </nav>
      <button
        type="button"
        onClick={onHelp}
        className={buttonClassName({ variant: 'text' }, 'mt-2')}
      >
        {t('find.help')}
      </button>
    </section>
  );
}
