/**
 * TeaserStoryCard: the story at the top of a shared chapter link, for a visitor who isn't
 * logged in (story S1-E4-04; board 3.8, Teaser.dc.html, the header card).
 *
 * Board values: a white card with 24 px corners and a soft shadow; the cover at 112 px wide on
 * the left (on top on phones), with its title only; the eyebrow "Shared with you · chapter 1 of 15"; the story's title
 * as the page's H1 in Funnel Display 800; "by <pen name>"; the blurb at 15 px / 1.6; the category and
 * status pills. The board's "15 chapters" and "1.2k reads" pills wait for public numbers
 * (S1-E3-07, after March). The teaser's doodles went with bundle G4 (no doodles in the liquid
 * glass design).
 * Who uses it: TeaserPage. What it reads: the story page's data (get_story_page()) and the
 * chapter's number; "of 15" only while the writer has marked a last chapter (CALM-6).
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { Eyebrow } from '@/components/ui/Eyebrow';
import { InfoPill } from '@/components/ui/InfoPill';

import type { ReaderChapter } from '../api/chapter';
import type { StoryPageData } from '../api/storyPage';
import { useSharedLinkTranslation } from '../registerSharedLinkTranslations';
import { languageAttributes } from '@/lib/text-direction';
import { chapterPhrase } from '@/lib/chapter-kinds';

/** What the card needs. */
interface TeaserStoryCardProps {
  story: StoryPageData;
  /**
   * The chapter's kind, its number among chapters and the marked last one's (CALM-6: null for
   * "chapter 1" without "of N"; CHAPTER-KINDS: a prologue is named, not numbered).
   */
  chapter: Pick<ReaderChapter, 'kind' | 'kindNumber' | 'lastKindNumber'>;
}

/**
 * The cover beside the teaser's title: the small "tile" size keeps the full title on a 112 px cover
 * (DoD: never clipped), and an uploaded cover shows once it passes its check (S1-E10-05).
 *
 * @returns the cover
 */
function TeaserCover({ story }: { story: TeaserStoryCardProps['story'] }) {
  return (
    <StoryCoverArt
      story={story}
      className="w-[112px] shrink-0 self-start"
      drawn={
        <DrawnCover
          title={story.title}
          choice={resolveCoverChoice(story)}
          size="tile"
          isDecorative
          className="w-[112px] shrink-0"
        />
      }
    />
  );
}

/**
 * "Shared with you · chapter 2 of 12", "· chapter 2" before the last one is marked, or
 * "· the prologue" for a named kind (CHAPTER-KINDS).
 *
 * @param t - the sharedLink namespace's translate function
 * @param chapter - the chapter's kind and numbers
 * @returns the eyebrow's words
 */
function sharedLine(t: TFunction<'sharedLink'>, chapter: TeaserStoryCardProps['chapter']): string {
  // Step 1: a chapter out of a marked total says "of N".
  if (
    chapter.kind === 'chapter' &&
    chapter.kindNumber !== null &&
    chapter.lastKindNumber !== null
  ) {
    return t('teaser.shared', { number: chapter.kindNumber, total: chapter.lastKindNumber });
  }
  // Step 2: otherwise the number alone, or the kind's name.
  return chapterPhrase(t, chapter, {
    numbered: 'teaser.sharedNumberOnly',
    named: 'teaser.sharedNamed',
  });
}

/**
 * Renders the card.
 *
 * @returns the story's card, with the page's H1
 */
export function TeaserStoryCard({ story, chapter }: TeaserStoryCardProps) {
  const { t } = useTranslation('reading');
  const { t: tSharedLink } = useSharedLinkTranslation();
  return (
    <section
      aria-labelledby="teaser-story-title"
      className="relative flex flex-col gap-6 rounded-card border border-border bg-surface p-6 shadow-[0_8px_24px_rgba(72,28,95,0.08)] sm:flex-row sm:p-6"
    >
      {/* The pen name is beside the cover, so the cover shows the title only, as on the board. */}
      <TeaserCover story={story} />
      <div className="flex min-w-0 flex-col gap-3 lg:pr-16">
        <Eyebrow>{sharedLine(tSharedLink, chapter)}</Eyebrow>
        <h1
          id="teaser-story-title"
          {...languageAttributes(story.languageCode)}
          className="m-0 type-title lg:type-display break-words"
        >
          {story.title}
        </h1>
        <p className="m-0 type-body text-ink-muted">
          {t('storyPage.by')}{' '}
          <strong className="font-semibold text-ink-heading">{story.writer.displayName}</strong>
        </p>
        {story.blurb !== '' && (
          <p
            {...languageAttributes(story.languageCode)}
            className="m-0 type-body leading-[1.6] text-ink-muted"
          >
            {story.blurb}
          </p>
        )}
        <div className="flex flex-wrap gap-2">
          <InfoPill tone="plum">
            {t(`categories.${story.categorySlug}`, {
              ns: 'writing',
              defaultValue: story.categorySlug,
            })}
          </InfoPill>
          {/* Robert, 6 Nov 2026: only "Ongoing" shows as a pill; "Completed" is a filter. */}
          {story.completionStatus === 'ongoing' && (
            <InfoPill tone="sage">{t('status.ongoing', { ns: 'writing' })}</InfoPill>
          )}
        </div>
      </div>
    </section>
  );
}
