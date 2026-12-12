/**
 * LandingCovers: three covers from a list, drawn for the landing's bands (NEWLOOK-3b; board A02,
 * the Read band's three covers and the classics card of "Why readers and writers stay").
 *
 * Every load picks three at random from the list's first page, and each cover is a link to its
 * story (Robert, 12 Dec 2026: "the Books there should also shuffle, but also they should be
 * clickable, so if people click on any of them, they are sent to that place"). Under each cover
 * the title and the writer (CoverCaption, canvas V91), inside the link, so the link is named by
 * the words it shows. Uploaded pictures are
 * not drawn here; every cover is the drawn or automatic one (CALM-4), which needs no picture
 * check. Nothing shows while the list loads or holds no story.
 * Who uses it: LandingStoryParts and LandingStay. What it calls: useStoryShelf (the shared lists,
 * which keep to ratings, blocks and removed content) and DrawnCover.
 */
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { CoverCaption } from '@/components/ui/CoverCaption';
import type { ListRequest } from '@/features/discovery/api/storyLists';
import { useStoryShelf } from '@/features/discovery/hooks/useStoryShelf';
import { useShuffledOnce } from '@/lib/shuffle';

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
 * @param props.isSmallCaption - true for covers under 110 px (the classics card): the smaller title
 * @returns the list of linked covers, or nothing
 */
export function LandingCovers({
  kind,
  coverClassName,
  isSmallCaption = false,
}: {
  kind: ListRequest['kind'];
  coverClassName: string;
  isSmallCaption?: boolean;
}) {
  const { shelf } = useStoryShelf(requestFor(kind));
  // Step 1: this page load's random order of the first page, then the first three of it.
  const stories = useShuffledOnce(shelf?.stories).slice(0, coverCount);
  if (stories.length === 0) return null;
  // Step 2: each cover is a link to its story page, with the title and writer under it (V91).
  // Covers line up at the top, so captions of different lengths don't push them out of line.
  return (
    <ul className="m-0 flex list-none items-start justify-center gap-4 p-0">
      {stories.map((story) => (
        <li key={story.id} className={coverClassName}>
          <Link
            to={`/s/${story.slug}`}
            className="block rounded-cover no-underline hover:opacity-90"
          >
            <DrawnCover
              title={story.title}
              choice={resolveCoverChoice(story)}
              size="card"
              isDecorative
              className="w-full"
            />
            <CoverCaption
              title={story.title}
              writer={story.writer.displayName}
              isSmall={isSmallCaption}
            />
          </Link>
        </li>
      ))}
    </ul>
  );
}
