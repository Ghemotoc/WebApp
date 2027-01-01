/**
 * MoreToTry: three ways on from /prompts: the guide on finding a story idea, the page about writing
 * and "Where to post your writing" (S1-E11-129).
 *
 * Under 600 px each is a row that opens.
 * Who shows it: PromptLibraryPage. What it calls: PhoneFold and useWebsiteLink.
 */
import { Link } from 'react-router';

import { PhosphorIcon } from '@/components/icons/PhosphorIcon';
import { promptsDrawings } from '@/components/icons/phosphor/promptsDrawings';
import { PhoneFold } from '@/components/ui/PhoneFold';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';

import { usePromptsTranslation } from '../registerPromptsTranslations';

/** The cards in the page's order, with the pages they open. */
const cards = [
  { key: 'idea', path: '/guides/finding-a-story-idea' },
  { key: 'write', path: '/c/write' },
  { key: 'where', path: '/c/where-to-post-your-writing' },
] as const;

/**
 * Renders the cards.
 *
 * @returns the section
 */
export function MoreToTry() {
  const { t } = usePromptsTranslation();
  const linkTo = useWebsiteLink();
  return (
    <section aria-labelledby="prompts-more">
      <h2 id="prompts-more" className="m-0 type-heading text-ink-heading sm:type-title">
        {t('more.title')}
      </h2>
      <div className="mt-3 grid grid-cols-[minmax(0,1fr)] gap-2 sm:mt-6 sm:gap-4 lg:grid-cols-3">
        {cards.map(({ key, path }) => (
          <PhoneFold
            key={key}
            heading={t(`more.${key}.title`)}
            picture={
              <span className="grid size-9 flex-none place-items-center rounded-field bg-surface-inner min-[600px]:size-14">
                <PhosphorIcon drawing={promptsDrawings[key]} size={24} />
              </span>
            }
            className="rounded-card bg-surface px-4 min-[600px]:p-6"
          >
            <p className="m-0 type-body text-ink min-[600px]:mt-2">{t(`more.${key}.body`)}</p>
            <p className="m-0 pb-2 min-[600px]:pt-1 min-[600px]:pb-0">
              <Link
                to={linkTo(path)}
                className="inline-flex min-h-11 items-center font-semibold text-link"
              >
                {t(`more.${key}.link`)}
              </Link>
            </p>
          </PhoneFold>
        ))}
      </div>
    </section>
  );
}
