/**
 * NoIdeaYet: "No idea yet? Pick a writing prompt." at the top of a new story (story S1-E21-01).
 *
 * A writer who came from a prompt, a guide's exercise or the home page's sketch already has an
 * idea, so they don't see it. Who shows it: NewStoryPage. What it calls: usePromptLinksTranslation.
 */
import { Link, useSearchParams } from 'react-router';

import { usePromptLinksTranslation } from '@/app/registerPromptLinksTranslations';

/** The parts of the address that say the writer brought an idea along. */
const ideaParameters = ['prompt', 'guide', 'from'] as const;

/**
 * Renders the line.
 *
 * @returns the line with its link to the prompts, or nothing when the writer brought an idea
 */
export function NoIdeaYet() {
  const { t } = usePromptLinksTranslation();
  const [searchParams] = useSearchParams();
  if (ideaParameters.some((name) => searchParams.has(name))) return null;
  return (
    <p className="m-0 type-body text-ink">
      {t('noIdea')}{' '}
      <Link to="/prompts" className="font-semibold text-link underline">
        {t('pickPrompt')}
      </Link>
    </p>
  );
}
