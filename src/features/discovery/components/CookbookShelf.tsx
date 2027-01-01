/**
 * CookbookShelf: the Cookbooks and guides shelf on Read and the four genre doors under it
 * (COOK-4e, board K06; cookbooks live since Robert, 18 Dec 2026, 21:34 UTC).
 *
 * The shelf is the cookbooks list (books with a published recipe or how-to chapter, newest
 * first), one line of at most 20 with "View" to its See all page (CLAUDE.md rule 20), and it shows
 * only once the list holds 5 or more books (board K06). Each card's second line says "Cookbook"
 * (a recipe inside) or "How-to" (only how-tos). Under the row, four doors open the genre pages of
 * Cookery, Crafts and making, Home and garden and Food and drink, each with how many books it
 * holds for this reader; a door with no books is left out.
 * Unlisted books never appear: the list and the counts both go through listed_stories().
 * Who shows it: DiscoverPage, just before the genre rows. What it calls: DiscoverShelf
 * (useStoryShelf → browse_stories('cookbooks')), useCookbookDoors → cookbook_genre_counts(),
 * useGenres for the doors' names (the same names the genre pages use as titles).
 */
import { Link } from 'react-router';

import { CookbookDoorIcon, type CookbookDoorIconName } from '@/components/icons/CookbookDoorIcon';
import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { genreName } from '@/features/writing/api/genres';
import { useGenres } from '@/features/writing/hooks/useGenres';

import type { CookbookDoor, CookbookDoorGenre } from '../api/cookbookDoors';
import { useCookbookDoors } from '../hooks/useCookbookDoors';
import { useRowSizeOnRead } from '../hooks/useRowSizeOnRead';
import { useStoryShelf } from '../hooks/useStoryShelf';
import { genrePageAddress, plainList } from '../lib/listAddresses';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { DiscoverShelf } from './DiscoverShelf';
import { RowToCome } from './RowToCome';

/** The fewest books before the shelf shows (board K06: "once the shelf holds 5 or more"). */
export const cookbookShelfMinimum = 5;

/** Each door's line icon, as the board draws it. */
const doorIcons: Record<CookbookDoorGenre, CookbookDoorIconName> = {
  cookery: 'pot',
  crafts_and_making: 'tool',
  home_and_garden: 'home',
  food_writing: 'pot',
};

/** The list the shelf shows: every cookbook and how-to, no chips. */
const cookbooksList = plainList('cookbooks');

/**
 * One door: the icon, the genre's name in bold, "N books" and a chevron, all one link.
 *
 * @param props.door - the genre and its count
 * @param props.name - the genre's name in the interface language
 * @returns the link
 */
function CookbookDoorLink({ door, name }: { door: CookbookDoor; name: string }) {
  const { t } = useDiscoveryTranslation();
  return (
    <Link
      to={genrePageAddress(door.genreSlug)}
      className="flex min-h-11 items-center gap-3 rounded-card border border-border bg-surface px-4 py-3 text-ink no-underline"
    >
      <CookbookDoorIcon name={doorIcons[door.genreSlug]} />
      <span className="flex min-w-0 grow flex-col">
        <b className="type-label">{name}</b>
        <span className="type-meta text-ink-muted">
          {t('cookbooks.books', { count: door.bookCount })}
        </span>
      </span>
      <ChevronRightIcon size={18} aria-hidden="true" />
    </Link>
  );
}

/**
 * The doors under the row: the genres with at least one book this reader may see.
 *
 * @returns the doors, or nothing while they load or when every count is 0
 */
function CookbookDoors() {
  const { t, i18n } = useDiscoveryTranslation();
  const { doors } = useCookbookDoors();
  const { genres } = useGenres();
  // Step 1: only doors that open onto something, each with the genre's own name.
  const shown = doors
    .map((door) => ({ door, genre: genres.find((known) => known.slug === door.genreSlug) }))
    .filter((entry) => entry.door.bookCount > 0 && entry.genre !== undefined);
  if (shown.length === 0) return null;
  // Step 2: a labelled list, two doors a line from 768 px and four from 1024 px.
  return (
    <ul
      aria-label={t('cookbooks.doorsLabel')}
      className="m-0 grid list-none gap-3 p-0 md:grid-cols-2 lg:grid-cols-4"
    >
      {shown.map(({ door, genre }) => (
        <li key={door.genreSlug}>
          <CookbookDoorLink
            door={door}
            name={genre === undefined ? '' : genreName(genre, i18n.language)}
          />
        </li>
      ))}
    </ul>
  );
}

/**
 * Renders the shelf and its doors, or nothing while the list holds fewer than 5 books.
 *
 * @param props.place - the row's place from the top of the page (S1-E20-05)
 * @returns the section or null
 */
export function CookbookShelf({ place }: { place?: number }) {
  const { t } = useDiscoveryTranslation();
  // The same cached list the shelf reads, to know whether the doors belong on the page.
  const rowSize = useRowSizeOnRead('categories');
  const { shelf, loadFailed } = useStoryShelf(cookbooksList, rowSize);
  // Step 1: nothing while it loads or while fewer than 5 books are out, so no row appears and
  // then vanishes (the shelf below reads the same cache, so it asks for nothing more).
  if (shelf === null) return loadFailed ? null : <RowToCome place={place} />;
  if (shelf.total < cookbookShelfMinimum) return null;
  // Step 2: the row, then the doors.
  return (
    <div className="flex flex-col gap-4">
      <DiscoverShelf
        title={t('lists.cookbooks')}
        request={cookbooksList}
        rowSize={rowSize}
        place={place}
        cardLines="cookbook"
      />
      <CookbookDoors />
    </div>
  );
}
