/**
 * PopularShelf: Discover's Popular shelf with its "Popular in" drop-down (bundle MARKETS-2, part
 * d; Robert, 8 Nov 2026).
 *
 * It starts on the reader's own country (usePopularIn). Picking another re-sorts the shelf; its
 * "View more" card opens the Popular See all page on the same country. While the reader's own
 * country has too few ranked stories, the row shows the overall ranking without the drop-down and
 * says nothing about it (S1-E20-02, board R4-SmallNumbers, approved by Robert, 31 Dec 2026).
 * Who uses it: DiscoverPage, for the "popular" word of the discover_shelves setting.
 * What it calls: DiscoverShelf, PlaceholderShelf, PopularInSelect, useStoryShelf.
 */
import { useState } from 'react';

import { PlaceholderShelf } from '@/components/ui/PlaceholderShelf';

import { popularInFor, type ListRequest } from '../api/storyLists';
import { useStartingPopularIn } from '../hooks/usePopularIn';
import { useRowSizeOnRead } from '../hooks/useRowSizeOnRead';
import { useStoryShelf } from '../hooks/useStoryShelf';
import { plainList } from '../lib/listAddresses';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { DiscoverShelf } from './DiscoverShelf';
import { PopularInSelect } from './PopularInSelect';
import { RowToCome } from './RowToCome';

/**
 * The row for one country. Board A04 (NEWLOOK-4) puts "Popular in" and its drop-down in the
 * heading row, before "View 54".
 *
 * @param props.country - the country the row ranks by ("everywhere" for the overall ranking)
 * @param props.isPicked - true once the reader picked the country here, so they can change it back
 * @param props.onChange - called with the country the reader picks
 * @param props.place - the row's place from the top of the page (S1-E20-05)
 * @returns the shelf
 */
function PopularRow({
  country,
  isPicked,
  onChange,
  place,
}: {
  country: string;
  isPicked: boolean;
  onChange: (country: string) => void;
  place: number | undefined;
}) {
  const { t } = useDiscoveryTranslation();
  const request: ListRequest = { ...plainList('popular'), popularIn: country };
  // The same cached list as the shelf, so this asks the server for nothing more.
  const rowSize = useRowSizeOnRead('popular');
  const { shelf } = useStoryShelf(request, rowSize);
  // A country was asked for and the database fell back to the overall ranking.
  const fellBack = popularInFor(request) !== null && shelf !== null && shelf.popularIn === null;
  return (
    <DiscoverShelf
      title={t('lists.popular')}
      request={request}
      rowSize={rowSize}
      cardLines="reads"
      holdsSpace
      place={place}
      headerAction={
        // A country the reader picked keeps its drop-down, or they couldn't pick another one.
        fellBack && !isPicked ? undefined : (
          <PopularInSelect
            id="discover-popular-in"
            value={country}
            onChange={onChange}
            isBesideHeading
          />
        )
      }
    />
  );
}

/**
 * Renders the shelf, once the starting country is known.
 *
 * @param props.place - the row's place from the top of the page (S1-E20-05)
 * @returns the shelf, or its waiting place while the reader's country loads
 */
export function PopularShelf({ place }: { place?: number }) {
  const { t } = useDiscoveryTranslation();
  const starting = useStartingPopularIn();
  // The reader's pick on this page; until they pick, the starting country.
  const [picked, setPicked] = useState<string | null>(null);
  const country = picked ?? starting;
  // The row's place is kept from the start: without it the rows below jumped down (S1-E4-12).
  if (country === null) {
    return (
      <>
        <PlaceholderShelf title={t('lists.popular')} holdsSpace />
        <RowToCome place={place} />
      </>
    );
  }
  return (
    <PopularRow country={country} isPicked={picked !== null} onChange={setPicked} place={place} />
  );
}
