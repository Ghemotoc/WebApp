/**
 * LandingCovers: three covers from a list, drawn for the landing's bands (NEWLOOK-3b; board A02,
 * the Read band's three covers and the classics card of "Why readers and writers stay").
 *
 * Every load picks three at random from the list's first page, titles that stay easy to read on a
 * small cover first (S1-E3-21), and each cover is a link to its story (Robert, 12 Dec 2026: "the
 * Books there should also shuffle, but also they should be clickable, so if people click on any
 * of them, they are sent to that place"). Each cover draws
 * the title and the writer on its label (canvas V92), and each link is named by the title and
 * writer its label shows, so the screen reader hears where it goes. Uploaded pictures are
 * not drawn here; every cover is the drawn or automatic one (CALM-4), which needs no picture
 * check. Nothing shows while the list loads or holds no story.
 * Who uses it: LandingStoryParts and LandingStay. What it calls: useStoryShelf (the shared lists,
 * which keep to ratings, blocks and removed content) and DrawnCover.
 */
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import type { ListedStory, ListRequest } from '@/features/discovery/api/storyLists';
import { useStoryShelf } from '@/features/discovery/hooks/useStoryShelf';
import { coverTitleFits } from '@/lib/cover-title';
import { coverWriterName } from '@/lib/coverWriterName';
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

/** The smallest share of its usual size a title may take and still be easy to read here. */
const easyToReadStep = 0.8;

/**
 * Puts the stories whose title stays easy to read on a phone-sized cover first, keeping their
 * order otherwise (S1-E3-21: "Om arternas uppkomst genom naturligt urval …" filled a whole cover).
 *
 * @param stories - the shuffled stories
 * @returns the same stories, the easy titles first
 */
function easyTitlesFirst(stories: ListedStory[]): ListedStory[] {
  const isEasy = (story: ListedStory) => {
    const { style, titleFont } = resolveCoverChoice(story);
    const writerName = coverWriterName(story.writer);
    const fits = coverTitleFits(story.title, style ?? 'label', titleFont ?? 'reading', writerName);
    return fits.small >= easyToReadStep;
  };
  return [...stories.filter(isEasy), ...stories.filter((story) => !isEasy(story))];
}

/**
 * Renders the covers: three equal columns, centered in whatever holds them.
 *
 * @param props.kind - the list to draw from: popular for the Read band, classics for the card
 * @param props.className - more classes for the row, such as its widest size
 * @returns the list of linked covers, or nothing
 */
export function LandingCovers({
  kind,
  className = '',
}: {
  kind: ListRequest['kind'];
  className?: string;
}) {
  const { shelf } = useStoryShelf(requestFor(kind));
  // Step 1: this page load's random order of the first page, then the first three easy titles.
  const stories = easyTitlesFirst(useShuffledOnce(shelf?.stories)).slice(0, coverCount);
  if (stories.length === 0) return null;
  // Step 2: each cover is a link to its story page, named by the words its label shows: the title
  // and the writer (canvas V92). The name holds the visible words in the same order, so a voice
  // user can say what they see (WCAG 2.5.3; axe label-content-name-mismatch).
  return (
    <ul className={`m-0 mx-auto grid w-full list-none grid-cols-3 gap-3 p-0 sm:gap-4 ${className}`}>
      {stories.map((story) => (
        <li key={story.id} className="min-w-0">
          <Link
            to={`/s/${story.slug}`}
            aria-label={`${story.title} ${coverWriterName(story.writer)}`.trim()}
            className="block rounded-cover hover:opacity-90"
          >
            <DrawnCover
              title={story.title}
              penName={coverWriterName(story.writer)}
              choice={resolveCoverChoice(story)}
              size="card"
              isDecorative
              className="w-full"
            />
          </Link>
        </li>
      ))}
    </ul>
  );
}
