/**
 * LandingCovers: three covers from a list, drawn for the landing's bands (NEWLOOK-3b; board A02,
 * the Read band's three covers and the classics card of "Why readers and writers stay").
 *
 * The covers are pictures beside a band that names its own link, so they are decorative: the
 * screen reader hears the band's words and its link, not three titles out of context. Uploaded
 * pictures are not drawn here; every cover is the drawn or automatic one (CALM-4), which needs
 * no picture check. Nothing shows while the list loads or holds no story.
 * Who uses it: LandingStoryParts and LandingStay. What it calls: useStoryShelf (the shared lists,
 * which keep to ratings, blocks and removed content) and DrawnCover.
 */
import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import type { ListRequest } from '@/features/discovery/api/storyLists';
import { useStoryShelf } from '@/features/discovery/hooks/useStoryShelf';

/** How many covers a band draws (board A02). */
const coverCount = 3;

/**
 * The list's request, with no filter.
 *
 * @param kind - the list
 * @returns the request
 */
function requestFor(kind: ListRequest['kind']): ListRequest {
  return {
    kind,
    key: null,
    categorySlug: null,
    completion: null,
    languageCode: null,
    sortOrder: null,
  };
}

/**
 * Renders the covers.
 *
 * @param props.kind - the list to draw from: popular for the Read band, classics for the card
 * @param props.coverClassName - each cover's width
 * @returns the row of covers, or nothing
 */
export function LandingCovers({
  kind,
  coverClassName,
}: {
  kind: ListRequest['kind'];
  coverClassName: string;
}) {
  const { shelf } = useStoryShelf(requestFor(kind));
  const stories = (shelf?.stories ?? []).slice(0, coverCount);
  if (stories.length === 0) return null;
  return (
    <div aria-hidden="true" className="flex items-end justify-center gap-4">
      {stories.map((story) => (
        <DrawnCover
          key={story.id}
          title={story.title}
          choice={resolveCoverChoice(story)}
          size="card"
          isDecorative
          className={coverClassName}
        />
      ))}
    </div>
  );
}
