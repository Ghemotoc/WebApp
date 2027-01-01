/**
 * ClassicsPassageCard: the passage on paper in the Classics page's band (NEWLOOK-4e, board A18
 * `.clpass`; a white card with the band's edge since S1-E20-01, board R11-Classics).
 *
 * A short passage from any chapter of a classic, never one rated above 13+, in the language the
 * page's chips picked (English when that language has none), with the raspberry bookmark at the
 * top right, where it comes from ("Author · Title"), Read from here and Another passage. The card
 * stays away while no classic fits, so the hero's words take the room.
 * Who shows it: ClassicsHero. What it calls: useLandingPassage (the landing's passage, migration
 * s1_e11_113's landing_passage(), which only quotes classics every country may read).
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { PassageLines } from '@/components/ui/PassageLines';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useLandingPassage } from '@/features/website/hooks/useLandingPassage';

import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/**
 * Renders the card.
 *
 * @param props.language - the language of the classic to quote ('ro', 'en', or the interface
 *   language for World)
 * @returns the card, or nothing while no passage fits
 */
export function ClassicsPassageCard({ language }: { language: string }) {
  const { t } = useDiscoveryTranslation();
  const { passage, showAnother } = useLandingPassage(language);
  if (passage === null) return null;
  // The address of the chapter the passage comes from, so Read from here opens it.
  const chapterAddress = `/s/${encodeURIComponent(passage.storySlug)}/${encodeURIComponent(passage.chapterCode)}`;
  return (
    <article
      aria-label={t('classicsPage.passageLabel')}
      className="relative flex min-w-0 flex-col gap-3 rounded-card border border-hero-line bg-page px-8 py-6 text-story-ink"
    >
      {/* The bookmark: small, its notch on the card's top edge (the cover ribbon rule). */}
      <span
        aria-hidden="true"
        className="absolute top-0 right-8 h-[43px] w-4 bg-link [clip-path:polygon(0_0,100%_0,100%_100%,50%_calc(100%-7px),0_100%)]"
      />
      <blockquote className="m-0 pr-10 font-story type-reading text-story-ink">
        <PassageLines passage={passage.passage} />
      </blockquote>
      <p className="m-0 type-meta text-ink-muted">
        <bdi>{passage.author}</bdi> · <bdi>{passage.storyTitle}</bdi>
      </p>
      <div className="mt-1 flex flex-wrap items-center gap-4">
        <Link
          to={chapterAddress}
          aria-label={t('classicsPage.readFromHereLabel', { title: passage.storyTitle })}
          className="font-semibold text-link underline underline-offset-[3px]"
        >
          {t('classicsPage.readFromHere')}
        </Link>
        <button
          type="button"
          onClick={showAnother}
          className={buttonClassName({ variant: 'secondary', size: 'small' })}
        >
          <ActionIcon name="refresh" size={18} />
          {t('classicsPage.anotherPassage')}
        </button>
      </div>
    </article>
  );
}
