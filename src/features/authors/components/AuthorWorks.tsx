/**
 * AuthorWorks: one grid of a classic writer's other works, with the kinds as filters
 * (story S1-E5-17; board A20: one grid, never a section for each kind).
 *
 * Seven covers a row on a computer, five on a tablet and two on a phone, with the kind under each
 * title. The buttons show only when there are two kinds or more; pressing one again shows every
 * work. "Show 20 more" adds the next ones below.
 * Who shows it: AuthorPage. What it calls: useAuthorWorks and ListedStoryCard.
 */
import { useState } from 'react';

import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import { Button } from '@/components/ui/Button';
import { Chip } from '@/components/ui/Chip';
import { Notice } from '@/components/ui/Notice';
import { PlaceholderShelf } from '@/components/ui/PlaceholderShelf';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { ListedStoryCard } from '@/features/discovery/components/ListedStoryCard';
import { storiesPerPage } from '@/features/discovery/hooks/useStoryList';

import { workKinds, type AuthorPageData, type WorkKind } from '../api/authorPage';
import { useAuthorWorks } from '../hooks/useAuthorWorks';
import { useAuthorPagesTranslation } from '../registerAuthorPagesTranslations';

/**
 * The kind buttons: "Fairy tales · 11".
 *
 * @returns the buttons, or nothing when every work is of one kind
 */
function KindButtons(props: {
  kinds: AuthorPageData['kinds'];
  picked: WorkKind | null;
  onPick: (kind: WorkKind | null) => void;
}) {
  const { t, i18n } = useAuthorPagesTranslation();
  if (props.kinds.length < 2) return null;
  const written = new Intl.NumberFormat(i18n.language);
  return (
    <div role="group" aria-label={t('works.filter')} className="flex min-w-0 flex-wrap gap-2">
      {props.kinds.map(({ kind, count }) => (
        <Chip
          key={kind}
          isPressed={kind === props.picked}
          onPressedChange={(isPressed) => props.onPick(isPressed ? kind : null)}
        >
          {`${t(`kindGroups.${kind}`)} · ${written.format(count)}`}
        </Chip>
      ))}
    </div>
  );
}

/**
 * The covers.
 *
 * @param props.stories - the works to show
 * @returns the grid, each card with its kind under the title
 */
function WorksGrid({ stories }: { stories: ListedStory[] }) {
  const { t } = useAuthorPagesTranslation();
  const covers = designsForRow(stories);
  const kindOf = (story: ListedStory) => workKinds.find((kind) => kind === story.workKind);
  return (
    <ul className="m-0 grid list-none grid-cols-2 gap-x-4 gap-y-8 p-0 min-[761px]:grid-cols-5 min-[761px]:gap-x-6 min-[1181px]:grid-cols-7">
      {stories.map((story, index) => {
        const kind = kindOf(story);
        return (
          <li key={story.slug} className="min-w-0">
            <ListedStoryCard
              story={story}
              cover={covers[index] ?? resolveCoverChoice(story)}
              metaLine={kind === undefined ? undefined : t(`kinds.${kind}`)}
              pillSet="languages"
            />
          </li>
        );
      })}
    </ul>
  );
}

/**
 * Renders the section.
 *
 * @param props.author - the page
 * @returns the heading, the kind buttons and the grid
 */
export function AuthorWorks({ author }: { author: AuthorPageData }) {
  const { t, i18n } = useAuthorPagesTranslation();
  const [kind, setKind] = useState<WorkKind | null>(null);
  const works = useAuthorWorks(author, kind);
  const more = new Intl.NumberFormat(i18n.language).format(storiesPerPage);
  return (
    <section aria-labelledby="author-works" className="grid min-w-0 gap-6">
      <div className="flex flex-wrap items-center gap-x-4 gap-y-3">
        <h2 id="author-works" className="m-0 type-heading text-ink-heading">
          {t(`works.${author.pronoun ?? 'unknown'}`)}
        </h2>
        <KindButtons kinds={author.kinds} picked={kind} onPick={setKind} />
      </div>
      {works.loadFailed && <Notice tone="error">{t('works.loadFailed')}</Notice>}
      {!works.isLoaded && !works.loadFailed && <PlaceholderShelf />}
      {works.isLoaded && <WorksGrid stories={works.stories} />}
      {works.hasMore && (
        <Button
          variant="secondary"
          className="justify-self-center"
          disabled={works.isLoadingMore}
          onClick={works.loadMore}
        >
          {works.isLoadingMore ? t('works.loadingMore') : t('works.showMore', { number: more })}
        </Button>
      )}
    </section>
  );
}
