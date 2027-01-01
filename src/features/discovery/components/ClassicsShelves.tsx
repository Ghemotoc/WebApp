/**
 * ClassicsShelves: the Classics page's language chips and shelves (NEWLOOK-4e; board A18
 * `.cllang` and the four `.srow.six` shelves).
 *
 * First the row "Language of the classics" (Romanian, English, World, translated) with Search the
 * classics at its right, then four shelves in the language the chips picked: that language's
 * classics, Poems, the wide ad slot, Plays and Short and complete (fewer than 10 chapters, every
 * one of them out). Each shelf is one line of at most 20, six covers from 1200 px, with View and
 * its arrows (CLAUDE.md rule 20); a shelf with nothing in it stays away.
 * A book shows once: each shelf leaves out the books of the shelves above it, and so the lower three
 * ask for more books than they show (S1-E20-12; components/BooksOnce.tsx). The server asks for the
 * same numbers (classicsReads() in server/start-data.ts): change both together.
 * Who shows it: ClassicsPage. What it calls: BooksOnce, DiscoverShelf (useStoryShelf → browse_stories(),
 * which keeps every reader rule: ratings, blocks, moderation, countries a classic is hidden in)
 * and PageAdSlot (the classics page's own slot, booked in Sponsors › Placements).
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { ChoiceChips } from '@/components/ui/ChoiceChips';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { everyLanguage, longShelfRows } from '@/lib/storyListQuestion';

import { type ListRequest } from '../api/storyLists';
import {
  classicsLanguageChoices,
  classicsLanguageCode,
  type ClassicsLanguageChoice,
} from '../lib/classicsLanguage';
import { plainList } from '../lib/listAddresses';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { BooksOnce } from './BooksOnce';
import { DiscoverShelf } from './DiscoverShelf';

/**
 * The chips and Search the classics, on one line from 600 px.
 *
 * @param props.choice - the chip pressed now
 * @param props.onChoose - switches the shelves to another chip
 * @returns the row
 */
function LanguageRow({
  choice,
  onChoose,
}: {
  choice: ClassicsLanguageChoice;
  onChoose: (choice: ClassicsLanguageChoice) => void;
}) {
  const { t } = useDiscoveryTranslation();
  const options = classicsLanguageChoices.map((value) => ({
    value,
    label: t(`classicsPage.language.${value}`),
  }));
  return (
    <div className="flex flex-wrap items-center justify-between gap-4">
      <ChoiceChips
        label={t('classicsPage.languageGroup')}
        options={options}
        value={choice}
        onChange={(value) => {
          // Only the three chips can come back; anything else is ignored.
          const picked = classicsLanguageChoices.find((known) => known === value);
          if (picked !== undefined) onChoose(picked);
        }}
      />
      <Link to="/search" className={buttonClassName({ variant: 'secondary', size: 'small' })}>
        <ActionIcon name="search" size={18} />
        {t('classicsPage.searchLink')}
      </Link>
    </div>
  );
}

/**
 * The four lists for one chip: the language's classics, then poems, plays and short ones.
 *
 * @param languageCode - the chip's filter (classicsLanguageCode)
 * @returns the requests, keyed by the shelf's title key
 */
function classicsShelfRequests(languageCode: string) {
  const base: ListRequest = { ...plainList('classics'), languageCode };
  return {
    poems: { ...base, categorySlug: 'poetry' },
    plays: { ...base, categorySlug: 'plays' },
    // Short and complete: fewer than 10 chapters (the search's Length filter) and every one out.
    short: { ...base, storyLength: 'short', completion: 'completed' },
    language: base,
  } satisfies Record<string, ListRequest>;
}

/**
 * Renders the chips and the shelves.
 *
 * @param props.choice - the chip pressed now
 * @param props.onChoose - switches the shelves to another chip
 * @returns the chips and shelves
 */
export function ClassicsShelves({
  choice,
  onChoose,
}: {
  choice: ClassicsLanguageChoice;
  onChoose: (choice: ClassicsLanguageChoice) => void;
}) {
  const { t } = useDiscoveryTranslation();
  const languageCode = classicsLanguageCode(choice);
  const requests = classicsShelfRequests(languageCode);
  // The ad hears the language only when one is picked; World is no filter, so no language.
  const adContext = { language: languageCode === everyLanguage ? null : languageCode };
  const shelfProps = { cardLines: 'writer', coversPerRow: 6 } as const;
  // A lower shelf loses books to the ones above it, so it asks for more than it shows.
  const lowerShelfProps = { ...shelfProps, rowSize: longShelfRows };
  return (
    <div className="flex flex-col gap-12">
      {/* Board A18: the chips sit 32 px above the first shelf (kit .cllang's -16 px margin). */}
      <div className="-mb-4">
        <LanguageRow choice={choice} onChoose={onChoose} />
      </div>
      {/* The places count from the top: a shelf leaves out the books of the ones above it. */}
      <BooksOnce>
        <DiscoverShelf
          title={t(`classicsPage.shelf.${choice}`)}
          request={requests.language}
          place={0}
          {...shelfProps}
        />
        <DiscoverShelf
          title={t('classicsPage.shelf.poems')}
          request={requests.poems}
          place={1}
          {...lowerShelfProps}
        />
        <PageAdSlot pageKey="classics" position={1} context={adContext} />
        <DiscoverShelf
          title={t('classicsPage.shelf.plays')}
          request={requests.plays}
          place={2}
          {...lowerShelfProps}
        />
        <DiscoverShelf
          title={t('classicsPage.shelf.short')}
          request={requests.short}
          place={3}
          {...lowerShelfProps}
        />
      </BooksOnce>
    </div>
  );
}
