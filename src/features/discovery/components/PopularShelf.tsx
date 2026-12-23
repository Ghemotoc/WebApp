/**
 * PopularShelf: Discover's Popular shelf with its "Popular in" drop-down (bundle MARKETS-2, part
 * d; Robert, 8 Nov 2026).
 *
 * It starts on the reader's own country (usePopularIn). Picking another re-sorts the shelf; its
 * "View more" card opens the Popular See all page on the same country.
 * Who uses it: DiscoverPage, for the "popular" word of the discover_shelves setting.
 * What it calls: DiscoverShelf, PlaceholderShelf, PopularInSelect, PopularInNote,
 * useStoryShelf.
 */
import { useState } from 'react';

import { PlaceholderShelf } from '@/components/ui/PlaceholderShelf';

import { popularInFor, type ListRequest } from '../api/storyLists';
import { useStartingPopularIn } from '../hooks/usePopularIn';
import { useStoryShelf } from '../hooks/useStoryShelf';
import { plainList } from '../lib/listAddresses';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { DiscoverShelf } from './DiscoverShelf';
import { PopularInNote } from './PopularInNote';
import { PopularInSelect } from './PopularInSelect';

/**
 * The note under the heading, only when the country asked for had too few ranked stories, so the
 * row doesn't keep an empty space above it the rest of the time.
 *
 * @param props.request - the row's list
 * @returns the note, or nothing
 */
function PopularNoteToolbar({ request }: { request: ListRequest }) {
  // The same cached list as the shelf, so this asks the server for nothing more.
  const { shelf } = useStoryShelf(request);
  return <PopularInNote request={request} rankedCountry={shelf?.popularIn} />;
}

/**
 * The row for one country. Board A04 (NEWLOOK-4) puts "Popular in" and its drop-down in the
 * heading row, before "View 54"; the note, when there is one, sits under the heading.
 *
 * @param props.country - the country the row ranks by ("everywhere" for the overall ranking)
 * @param props.onChange - called with the country the reader picks
 * @returns the shelf
 */
function PopularRow({
  country,
  onChange,
}: {
  country: string;
  onChange: (country: string) => void;
}) {
  const { t } = useDiscoveryTranslation();
  const request: ListRequest = { ...plainList('popular'), popularIn: country };
  // The same cached list as the shelf, so this asks the server for nothing more.
  const { shelf } = useStoryShelf(request);
  // The note shows only when a country was asked for and the database fell back to everywhere.
  const fellBack = popularInFor(request) !== null && shelf !== null && shelf.popularIn === null;
  return (
    <DiscoverShelf
      title={t('lists.popular')}
      request={request}
      cardLines="reads"
      holdsSpace
      headerAction={
        <PopularInSelect id="discover-popular-in" value={country} onChange={onChange} />
      }
      toolbar={fellBack ? <PopularNoteToolbar request={request} /> : undefined}
    />
  );
}

/**
 * Renders the shelf, once the starting country is known.
 *
 * @returns the shelf, or its waiting place while the reader's country loads
 */
export function PopularShelf() {
  const { t } = useDiscoveryTranslation();
  const starting = useStartingPopularIn();
  // The reader's pick on this page; until they pick, the starting country.
  const [picked, setPicked] = useState<string | null>(null);
  const country = picked ?? starting;
  // The row's place is kept from the start: without it the rows below jumped down (S1-E4-12).
  if (country === null) return <PlaceholderShelf title={t('lists.popular')} holdsSpace />;
  return <PopularRow country={country} onChange={setPicked} />;
}
