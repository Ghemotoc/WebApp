/**
 * AuthorStartHere: the box "Start here" with the cover and the description of the writer's most
 * read work (story S1-E5-17; board A20).
 *
 * Who shows it: AuthorPage. What it calls: StoryCoverArt and DrawnCover.
 */
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { languageAttributes } from '@/lib/text-direction';

import { useAuthorPagesTranslation } from '../registerAuthorPagesTranslations';

/**
 * Renders the box.
 *
 * @param props.best - the work to start with
 * @returns the box
 */
export function AuthorStartHere({ best }: { best: ListedStory }) {
  const { t } = useAuthorPagesTranslation();
  const cover = (
    <DrawnCover
      title={best.title}
      penName={best.writer.displayName}
      choice={resolveCoverChoice(best)}
      size="card"
      isDecorative
      className="w-full"
    />
  );
  return (
    <section
      aria-labelledby="author-start-here"
      className="grid grid-cols-[minmax(0,1fr)] items-center gap-6 rounded-card border border-border bg-surface p-6 min-[761px]:grid-cols-[180px_minmax(0,1fr)] min-[761px]:gap-8 min-[761px]:p-8"
    >
      <div className="w-[160px] max-w-full min-[761px]:w-full">
        <StoryCoverArt story={best} drawn={cover} className="w-full" />
      </div>
      <div className="grid min-w-0 justify-items-start gap-4">
        <h2 id="author-start-here" className="m-0 type-heading text-ink-heading">
          {t('startHere')}
        </h2>
        {/* The title is drawn on the cover for the eye; here it is text for everyone. */}
        <div {...languageAttributes(best.languageCode)} className="grid min-w-0 gap-2">
          <p className="m-0 font-heading type-subheading wrap-anywhere text-ink-heading">
            {best.title}
          </p>
          {best.blurb !== null && best.blurb !== '' && (
            <p className="m-0 type-long wrap-anywhere">{best.blurb}</p>
          )}
        </div>
        <Link to={`/s/${best.slug}`} className={buttonClassName({ variant: 'secondary' })}>
          {t('startReading')}
        </Link>
      </div>
    </section>
  );
}
