/**
 * WriteIdeaLinks: two small links under the buttons at the top of Write, to the writing prompts and
 * the Writers' hub (story S1-E21-01), so a writer without an idea finds one where they start.
 *
 * Who shows it: WritingHeader (a writer with stories) and WriteEmptyState (no story yet). What it
 * calls: usePromptLinksTranslation and the text button's look.
 */
import { Link } from 'react-router';

import { usePromptLinksTranslation } from '@/app/registerPromptLinksTranslations';
import { buttonClassName } from '@/components/ui/buttonStyles';

/** The text button: 44 px tall for a finger, 24 px beside a mouse (Sasha, 1 Jan 2027). */
const linkClasses = buttonClassName({ variant: 'text' }, 'h-11 min-[1024px]:h-6');

/**
 * Renders the two links side by side; they wrap only when a language needs the room.
 *
 * @returns the links
 */
export function WriteIdeaLinks() {
  const { t } = usePromptLinksTranslation();
  return (
    <div className="flex flex-wrap items-center gap-x-6 min-[1024px]:mt-1">
      <Link to="/prompts" className={linkClasses}>
        {t('writingPrompts')}
      </Link>
      <Link to="/hub" className={linkClasses}>
        {t('writersHub')}
      </Link>
    </div>
  );
}
