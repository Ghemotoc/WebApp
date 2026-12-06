/**
 * FeaturedBand: Featured this week, the sky block at the top of the Read page (story S1-E5-10;
 * redrawn in NEWLOOK-4 to board A04 of the website new look, approved by Robert on 4 Dec 2026,
 * 19:39 UTC; kit `.newch.feat`).
 *
 * Staff pick up to five stories (Stories › Featured); the block shows the ones this reader may
 * see, one at a time, in the staff's order. With no picks the block is not drawn at all: there is
 * no automatic fallback (Robert, 6 Nov 2026: staff set it up).
 * Board A04: the sky card (16 px corner, the cover with the staff-pick ribbon on the left, the
 * words in the middle) and, at its top right, "1 of 3" with Previous and Next. The block moves
 * only when the reader presses an arrow: the board draws no dots and no pause button, so it no
 * longer turns by itself (docs/board-fixes.md). It stays a labelled carousel (WAI-ARIA carousel
 * pattern): the slide is a group named "1 of 3: title", and a change is announced politely.
 * Who shows it: DiscoverPage. What it calls: useFeaturedStories → featured_stories_now(),
 * FeaturedSlide and ShelfArrow.
 */
import { useState } from 'react';

import { ChevronLeftIcon } from '@/components/icons/ChevronLeftIcon';
import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { ShelfArrow } from '@/components/ui/ShelfArrows';

import { useFeaturedStories } from '../hooks/useFeaturedStories';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { FeaturedSlide } from './FeaturedSlide';

/** What the "1 of 3" corner needs. */
interface FeaturedNavProps {
  position: number;
  count: number;
  onPrevious: () => void;
  onNext: () => void;
}

/**
 * The block's top-right corner: where the reader is and the two arrows (kit `.fnav`).
 *
 * @returns the corner, or null when there is one story only
 */
function FeaturedNav({ position, count, onPrevious, onNext }: FeaturedNavProps) {
  const { t } = useDiscoveryTranslation();
  if (count < 2) return null;
  return (
    <div className="flex shrink-0 items-center gap-2 self-start">
      <span className="type-meta">{t('featured.position', { position, count })}</span>
      <ShelfArrow label={t('featured.previous')} isDisabled={position === 1} onPress={onPrevious}>
        <ChevronLeftIcon size={18} />
      </ShelfArrow>
      <ShelfArrow label={t('featured.next')} isDisabled={position === count} onPress={onNext}>
        <ChevronRightIcon size={18} />
      </ShelfArrow>
    </div>
  );
}

/**
 * Renders the block, or nothing when no story is featured for this reader.
 *
 * @returns the carousel section or null
 */
export function FeaturedBand() {
  const { t } = useDiscoveryTranslation();
  const { stories } = useFeaturedStories();
  const [index, setIndex] = useState(0);
  // Step 1: keep the index inside the list, in case staff took a pick away while the page was open.
  const safeIndex = Math.min(index, Math.max(stories.length - 1, 0));
  const story = stories[safeIndex];
  if (story === undefined) return null;

  return (
    <section
      aria-roledescription={t('featured.carousel')}
      aria-label={t('featured.label')}
      data-testid="featured-band"
      className="flex flex-col-reverse gap-6 rounded-card bg-card-sky p-6 text-on-card sm:flex-row sm:items-start sm:gap-8 sm:p-8"
    >
      {/* Step 2: the slide, announced politely when an arrow changes it. */}
      <div aria-live="polite" className="min-w-0 flex-1">
        <FeaturedSlide story={story} position={safeIndex + 1} count={stories.length} />
      </div>
      {/* Step 3: "1 of 3" and the arrows, at the top right (on a phone, above the slide). */}
      <FeaturedNav
        position={safeIndex + 1}
        count={stories.length}
        onPrevious={() => setIndex(Math.max(safeIndex - 1, 0))}
        onNext={() => setIndex(Math.min(safeIndex + 1, stories.length - 1))}
      />
    </section>
  );
}
