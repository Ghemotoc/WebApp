/**
 * HomeSideContinue: "Continue reading" in Home's side column (NEWLOOK-3, board A01 of the website
 * new look: up to three 96 px covers side by side, each with its place under it, "Ch 6 of 22",
 * and "Library" at the top right).
 *
 * The stories the reader has a place in, newest place first, as the Library lists them, skipping
 * the first one: that one already fills the New chapter block above. Each cover opens the reader
 * at the place. Continue reading keeps 96 px covers (Robert, 4 Dec 2026). Hidden while nothing
 * else is being read.
 * On the Read page (NEWLOOK-4, board A04) nothing fills a New chapter block, so it starts from the
 * first story (skipFirst false).
 * Who shows it: MemberHomePage and DiscoverPage. What it calls: useLibraryOverview, continueAddress, DrawnCover
 * and StoryCoverArt.
 */
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import type { ContinueReadingItem } from '@/features/library/api/library';
import { useLibraryOverview } from '@/features/library/hooks/useLibraryOverview';
import { continueAddress } from '@/features/library/lib/places';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { chapterOfPhrase } from '@/lib/chapter-kinds';

import { useHubTranslation } from '../registerHubTranslations';

import { HomeSectionHead } from './HomeSectionHead';

/** How many covers fit the 400 px column at 96 px with 12 px gaps (board A01: three). */
const coverLimit = 3;

/**
 * One cover and its short place line.
 *
 * @param props.item - the story and the reader's place
 * @returns the list item
 */
function ContinueCover({ item }: { item: ContinueReadingItem }) {
  const { t } = useHubTranslation();
  // Step 1: the short place, "Ch 6 of 22", "Ch 6" or the named kind ("Prologue").
  const place = chapterOfPhrase(t, item.place.kindPlace, {
    numberedOf: 'hub.home.sideContinue.place',
    numbered: 'hub.home.sideContinue.placeNumberOnly',
    named: 'hub.home.sideContinue.placeNamed',
  });
  // Step 2: a 96 px cover; the link's name reads the title and the place, so the cover is quiet.
  const drawn = (
    <DrawnCover
      title={item.story.title}
      choice={resolveCoverChoice(item.story)}
      size="card"
      isDecorative
      className="w-full"
    />
  );
  return (
    <li className="flex w-24 flex-none flex-col gap-2">
      <Link
        to={continueAddress(item.story.slug, item.place)}
        aria-label={t('hub.home.sideContinue.label', { title: item.story.title, place })}
        className="block no-underline"
      >
        <StoryCoverArt story={item.story} drawn={drawn} className="w-24" />
      </Link>
      <p className="m-0 type-meta text-ink-muted">{place}</p>
    </li>
  );
}

/**
 * Renders the card, or nothing while the Library loads or holds no story to show.
 *
 * @param props.skipFirst - true on Home, where the first story fills the New chapter block above
 *   (the default); false on the Read page, which has no such block
 * @returns the section or null
 */
export function HomeSideContinue({ skipFirst = true }: { skipFirst?: boolean }) {
  const { t } = useHubTranslation();
  const { overview } = useLibraryOverview();
  // Step 1: Home skips the story its New chapter block already shows; Read starts at the first.
  const firstIndex = skipFirst ? 1 : 0;
  const items = (overview?.continueReading ?? []).slice(firstIndex, firstIndex + coverLimit);
  if (items.length === 0) return null;
  return (
    <section
      aria-labelledby="home-side-continue"
      className="flex flex-col gap-3 rounded-card border border-hairline bg-paper p-6"
    >
      <HomeSectionHead
        headingId="home-side-continue"
        heading={t('hub.continue.heading')}
        linkTo="/library"
        linkWords={t('hub.home.sideContinue.library')}
        size="side"
      />
      <ul className="m-0 flex list-none gap-3 overflow-hidden p-0">
        {items.map((item) => (
          <ContinueCover key={item.story.slug} item={item} />
        ))}
      </ul>
    </section>
  );
}
