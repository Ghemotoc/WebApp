/**
 * FeaturedSlide: one story in Featured this week, the sky block at the top of the Read page
 * (story S1-E5-10; redrawn in NEWLOOK-4 to board A04 of the website new look, kit `.newch.feat`).
 *
 * Board values: the 140 px cover on the left with the staff-pick ribbon; beside it the title and a facts line
 * "Featured this week · staff pick", the title (Literata 32/38), one meta line "writer · category
 * · rating · 18k reads · 15 chapters", the blurb in two lines at most, then "Read the story" (the
 * page's one main button) and "Add to library" (quiet, with a plus). The reads total shows only
 * when the list carries it. The cover is decorative here (the title is the heading beside it), so
 * it is hidden from screen readers; the ribbon's "Staff pick" is said by the facts line.
 * Who shows it: FeaturedBand. What it calls: StoryCoverArt and DrawnCover (the cover every shelf
 * draws), StaffPickRibbon, buttonClassName and FeaturedLibraryButton.
 */
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { StaffPickRibbon } from '@/components/covers/StaffPickRibbon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { hasSome } from '@/lib/publicCounts';

import type { ListedStory } from '../api/storyLists';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { FeaturedLibraryButton } from './FeaturedLibraryButton';

/** What a slide needs. */
export interface FeaturedSlideProps {
  story: ListedStory;
  /** Its place in the block, from 1, and how many there are, for the slide's name. */
  position: number;
  count: number;
}

/**
 * The 140 px cover with the ribbon, the same drawing every shelf uses, so the whole title shows
 * (DoD covers).
 *
 * @param props.story - the featured story
 * @param props.ribbonLabel - "Staff pick", for the ribbon
 * @returns the decorative cover
 */
function SlideCover({ story, ribbonLabel }: { story: ListedStory; ribbonLabel: string }) {
  const drawn = (
    <DrawnCover
      title={story.title}
      penName={story.writer.displayName}
      choice={resolveCoverChoice(story)}
      size="shelf"
      isDecorative
      className="w-full"
    />
  );
  return (
    <div className="relative w-[140px] shrink-0">
      <div aria-hidden="true">
        <StoryCoverArt story={story} drawn={drawn} className="w-full" />
      </div>
      <StaffPickRibbon label={ribbonLabel} />
    </div>
  );
}

/**
 * The one meta line under the title: writer, category, rating, reads (when known) and chapters,
 * joined by middots the way board A04 writes it.
 *
 * @param story - the featured story
 * @param t - the discovery namespace's translate function
 * @param language - the interface language, for the short reads number ("18k")
 * @returns the line's text
 */
function slideLine(
  story: ListedStory,
  t: ReturnType<typeof useDiscoveryTranslation>['t'],
  language: string,
): string {
  // Step 1: who wrote it, then the category and the rating in the story page's words.
  const parts = [
    story.writer.displayName,
    t(`categories.${story.categorySlug}`, { ns: 'writing', defaultValue: story.categorySlug }),
    t(`rating.${story.rating}`, { ns: 'writing' }),
  ];
  // Step 2: the reads total, short ("18k"), from the first read on (S1-E20-02).
  if (hasSome(story.reads)) {
    const formatted = new Intl.NumberFormat(language, { notation: 'compact' }).format(story.reads);
    parts.push(t('featured.reads', { count: story.reads, formatted }));
  }
  // Step 3: how many chapters it has.
  parts.push(t('featured.chapters', { count: story.chapterCount }));
  return parts.join(' · ');
}

/**
 * Renders the slide.
 *
 * @returns the slide group
 */
export function FeaturedSlide({ story, position, count }: FeaturedSlideProps) {
  const { t, i18n } = useDiscoveryTranslation();
  return (
    <div
      role="group"
      aria-roledescription={t('featured.slide')}
      aria-label={t('featured.slideLabel', { position, count, title: story.title })}
      className="flex flex-col gap-6 sm:flex-row sm:items-start sm:gap-8"
    >
      <SlideCover story={story} ribbonLabel={t('featured.staffPick')} />
      <div className="flex min-w-0 flex-1 flex-col items-start">
        <h2 className="mt-0 mb-1 type-title break-words">{story.title}</h2>
        {/* No small label above the title (S1-E20-10): "Staff pick" opens the facts line. */}
        <p className="m-0 type-body">
          <strong className="font-semibold">{t('featured.staffPick')}</strong>
          {` · ${slideLine(story, t, i18n.language)}`}
        </p>
        {story.blurb !== '' && (
          <p className="mt-3 mb-0 line-clamp-2 max-w-[56ch] type-body">{story.blurb}</p>
        )}
        <div className="mt-4 flex flex-wrap items-center gap-3">
          <Link to={`/s/${story.slug}`} className={buttonClassName({ variant: 'primary' })}>
            {t('featured.readStory')}
          </Link>
          <FeaturedLibraryButton storySlug={story.slug} />
        </div>
      </div>
    </div>
  );
}
