/**
 * WeekBand: the prompt of this week on /prompts, in the dark band under the top, with the newest
 * three stories from it (S1-E11-129; the drawing Robert approved on 31 Dec 2026, 23:37 UTC).
 *
 * Who shows it: PromptLibraryPage, when a weekly prompt runs today. What it calls: promptWritePath()
 * and promptShelfItems() of the Writers' hub, so a story looks the same in both places.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { useSession } from '@/features/auth/hooks/useSession';
import type { PromptOnPage } from '@/features/hub/api/promptsPage';
import { promptPlacePath, promptWritePath } from '@/features/hub/lib/promptAddresses';
import { promptShelfItems } from '@/features/hub/lib/promptShelfItems';
import { earlierPromptsPath } from '@/lib/promptLibrary';

import { usePromptsLinks } from '../hooks/usePromptsLinks';
import { usePromptsTranslation } from '../registerPromptsTranslations';

/** How many covers the white box shows; the others are on the page with the earlier prompts. */
const coversInBox = 3;

/**
 * The prompt with its button and the way to the earlier ones, in white on the band.
 *
 * @returns the left part
 */
function WeekWords({ week }: { week: PromptOnPage }) {
  const { t } = usePromptsTranslation();
  const { userId } = useSession();
  const linkTo = usePromptsLinks();
  return (
    <div className="genre-band min-w-0">
      <h2 id="prompts-week" className="m-0 type-subheading">
        {t('week.title')}
      </h2>
      <div lang={week.wordsLanguage}>
        {week.tagName !== null && (
          <p className="m-0 mt-2 type-h2 wrap-break-word sm:mt-3 sm:type-display">
            {week.tagName}
          </p>
        )}
        <p className="m-0 mt-2 type-body sm:mt-4 sm:type-lead">{week.words}</p>
      </div>
      <div className="mt-5 flex flex-wrap items-center gap-x-6 gap-y-2 sm:mt-8">
        <Link
          to={promptWritePath(week.promptId, userId !== null)}
          rel="nofollow"
          className={buttonClassName({ variant: 'onFooter' }, 'bg-on-footer text-footer-band')}
        >
          {t('week.write')}
        </Link>
        <Link to={linkTo(earlierPromptsPath)} className={buttonClassName({ variant: 'text' })}>
          {t('week.earlier')}
        </Link>
      </div>
    </div>
  );
}

/**
 * The white box: the newest covers, or the line that invites the first writer.
 *
 * @returns the right part
 */
function WeekStories({ week }: { week: PromptOnPage }) {
  const { t } = usePromptsTranslation();
  const linkTo = usePromptsLinks();
  const items = promptShelfItems(week.stories.slice(0, coversInBox));
  return (
    <div className="min-w-0 rounded-card bg-surface-inner p-4 sm:p-8">
      <h3 className="m-0 type-subheading text-ink-heading">{t('week.stories')}</h3>
      {items.length === 0 ? (
        <p className="m-0 mt-2 type-body text-ink sm:type-long">{t('week.empty')}</p>
      ) : (
        <ul className="m-0 mt-4 grid list-none grid-cols-3 gap-3 p-0 sm:gap-4">
          {items.map((item) => (
            <li key={item.key} className="relative min-w-0">
              {item.content}
            </li>
          ))}
        </ul>
      )}
      {week.total > coversInBox && (
        <Link
          to={linkTo(promptPlacePath(week.promptId))}
          className={buttonClassName({ variant: 'text' }, 'mt-2')}
        >
          {t('band.more')}
          <span className="sr-only">: {t('week.stories')}</span>
        </Link>
      )}
    </div>
  );
}

/**
 * Renders the band.
 *
 * @param props.week - the prompt of this week with its stories
 * @returns the section
 */
export function WeekBand({ week }: { week: PromptOnPage }) {
  return (
    <section
      aria-labelledby="prompts-week"
      className="grid grid-cols-[minmax(0,1fr)] items-center gap-4 rounded-card bg-footer-band px-4 py-6 sm:gap-8 sm:p-10 lg:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)] lg:gap-16 lg:px-16 lg:py-14"
    >
      <WeekWords week={week} />
      <WeekStories week={week} />
    </section>
  );
}
