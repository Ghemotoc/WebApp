/**
 * StoryCard: one story in a row of covers (story S1-E1-03; redrawn in bundle CALM-4).
 *
 * The rules (the simplified design, Robert, 20 Nov 2026; Shelf/README.md and BookCover/README.md):
 *   - The cover takes its width from its column: a fifth of the row on wide screens (Shelf), or the
 *     See all grid's column. It keeps its shape and draws its title in full (DoD covers).
 *   - The cover carries the title and the writer on its paper label (canvas V92, Robert,
 *     12 Dec 2026, option C: "the only place where we have title and writer"). Under the cover
 *     only extra facts stay (the meta line: a place, a count, "new chapter"). A caller that passes
 *     no writer keeps the older layout: the title written under the cover.
 *   - The whole card is one link. The drawn cover is hidden from screen readers and the title and
 *     writer are written for them as text, so the link's name is "Title Writer" plus the facts.
 *   - Continue reading adds a 2 px thread line under the cover with the progress, and the value in
 *     the link's name ("72% read").
 *   - A Library card whose story has a chapter out since the reader last read it shows a 12 px
 *     dark dot with a white ring at the cover's top right, the same in every theme because covers
 *     keep their colours; the caller says it in words in the meta line too (design books item 16,
 *     "Show what is inside").
 *   - The writer is the pen name, else @username (display_name), and a classic's author.
 * Who uses it: rows on Read and Discover (ListedStoryCard), the Library, profiles and /design.
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { DrawnCover } from '@/components/covers/DrawnCover';
import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { languageAttributes } from '@/lib/text-direction';
import { cn } from '@/lib/utils';

/** What a StoryCard needs. */
export interface StoryCardProps {
  title: string;
  /**
   * The writer drawn on the cover under the title (canvas V92): the pen name, else @username, or
   * a classic's author. Left out, the title is written under the cover as before.
   */
  writer?: string;
  /**
   * Extra facts under the cover, such as "3.4k reads" or "Fiction · chapter 14 of 15"; the caller
   * formats it in the reader's language. An empty string draws no line.
   */
  metaLine: string;
  /**
   * A second meta line under the first, such as the Read page's "**New chapter 22** · 5 hours ago"
   * or "18k reads" (board A04, kit `.m1`, NEWLOOK-4); bold words in it draw in the heading colour.
   */
  secondLine?: ReactNode;
  cover: DrawnCoverChoice;
  href: string;
  /** An optional InfoPill such as "Chapter 15". */
  pill?: ReactNode;
  /**
   * Draws the cover in place of the drawn one, given the drawn one as its fall-back: an uploaded
   * cover passes StoryCoverArt here (S1-E10-05), so this shared card stays free of features.
   */
  wrapCover?: (drawnCover: ReactNode) => ReactNode;
  /** How much of the story the reader has read, 0 to 100, for Continue reading rows. */
  progressPercent?: number;
  /** True when a chapter came out since the reader last read: the dot on the cover (books 16). */
  hasNewChapter?: boolean;
  /**
   * The story's language ("ja"), set as `lang` on the title so screen readers and search engines
   * read it in that language (WCAG 3.1.2; S1-E3-01). Left out, the title takes the page's.
   */
  language?: string;
  /**
   * The story's place on a ranked list ("1" before the title, board A05's `.rkn`: Literata 600
   * 20/20; NEWLOOK-4b), or nothing on an unranked one. A screen reader hears "Number 1,".
   */
  rank?: number;
}

/**
 * The rank before a ranked list's title: the number for the eye, "Number 1," for a screen reader.
 *
 * @param props.rank - the place, from 1
 * @returns the number
 */
function RankNumber({ rank }: { rank: number }) {
  const { t } = useTranslation();
  return (
    <>
      <span aria-hidden="true" className="mr-2 inline-block min-w-6 type-subheading">
        {rank}
      </span>
      <span className="sr-only">{t('shelf.rankNumber', { ns: 'common', rank })} </span>
    </>
  );
}

/**
 * The 2 px progress line under a cover: the thread on its track. Decorative, because the link's
 * name carries the value.
 */
function ProgressLine({ percent }: { percent: number }) {
  const clamped = Math.min(100, Math.max(0, Math.round(percent)));
  return (
    <span aria-hidden="true" className="mt-2 block h-0.5 w-full bg-[var(--track)]">
      <span className="block h-full bg-thread" style={{ width: `${String(clamped)}%` }} />
    </span>
  );
}

/**
 * Renders the card as one link to the story.
 *
 * @returns the card
 */
export function StoryCard({
  title,
  writer,
  metaLine,
  secondLine,
  cover,
  href,
  pill,
  wrapCover,
  progressPercent,
  hasNewChapter = false,
  language,
  rank,
}: StoryCardProps) {
  // Canvas V92: with a writer, the cover carries the title and the writer, and nothing names the
  // story under it; without one (the /design samples), the title is written under it as before.
  const isNamedOnCover = writer !== undefined && writer.trim() !== '';
  // The drawn cover is decorative: the title (and writer) are text below, for screen readers.
  const drawnCover = (
    <DrawnCover
      title={title}
      penName={isNamedOnCover ? writer : undefined}
      choice={cover}
      size="shelf"
      isDecorative
      className="w-full"
    />
  );
  return (
    // min-w-0 with break-words on the title: a title that is one long word wraps inside the card
    // instead of running over the next one (GAPS-6 break test, 10 Nov 2026).
    <a href={href} className="flex w-full min-w-0 flex-col no-underline">
      <span className="relative block">
        {wrapCover === undefined ? drawnCover : wrapCover(drawnCover)}
        {/* The new-chapter dot: decorative, because the meta line says it in words. */}
        {hasNewChapter && (
          <span
            aria-hidden="true"
            data-new-chapter-dot
            className="absolute top-2 right-2 size-3 rounded-full bg-(--new-dot) ring-2 ring-(--new-dot-ring)"
          />
        )}
      </span>
      {progressPercent !== undefined && <ProgressLine percent={progressPercent} />}
      {pill !== undefined && <span className="mt-3">{pill}</span>}
      <CardName
        title={title}
        writer={isNamedOnCover ? writer : undefined}
        language={language}
        rank={rank}
      />
      <CardFacts
        metaLine={metaLine}
        secondLine={secondLine}
        isNamedOnCover={isNamedOnCover}
        progressPercent={progressPercent}
      />
    </a>
  );
}

/**
 * The story's name under the cover. With a writer (canvas V92) the cover already shows the title
 * and writer, so here they are written for screen readers only, and a ranked list keeps its
 * number in sight; without one, the title is written in sight as before.
 *
 * @param props.title - the story's title
 * @param props.writer - the writer drawn on the cover, if any
 * @param props.language - the title's language, for `lang`
 * @param props.rank - the place on a ranked list, if any
 * @returns the name
 */
function CardName(props: { title: string; writer?: string; language?: string; rank?: number }) {
  const { title, writer, language, rank } = props;
  if (writer === undefined) {
    return (
      <span className="mt-2 type-label break-words text-ink-heading">
        {rank !== undefined && <RankNumber rank={rank} />}
        <span {...languageAttributes(language)}>{title}</span>
      </span>
    );
  }
  return (
    <>
      {rank !== undefined && (
        <span className="mt-2 type-label text-ink-heading">
          <RankNumber rank={rank} />
        </span>
      )}
      <span className="sr-only">
        <span {...languageAttributes(language)}>{title}</span> {writer}{' '}
      </span>
    </>
  );
}

/**
 * The facts under the cover: the meta line (skipped when empty), the second line, and the
 * progress in words for a screen reader.
 *
 * @param props.metaLine - the caller's facts, or an empty string for none
 * @param props.secondLine - an optional second line
 * @param props.isNamedOnCover - true when the cover carries the name, so the facts start lower
 * @param props.progressPercent - the share read, if the card shows progress
 * @returns the lines
 */
function CardFacts(props: {
  metaLine: string;
  secondLine?: ReactNode;
  isNamedOnCover: boolean;
  progressPercent?: number;
}) {
  const { t } = useTranslation();
  const { metaLine, secondLine, isNamedOnCover, progressPercent } = props;
  return (
    <>
      {metaLine !== '' && (
        <span className={cn('type-meta break-words', isNamedOnCover && 'mt-2')}>{metaLine}</span>
      )}
      {secondLine !== undefined && (
        <span className="type-meta break-words text-ink-muted [&_b]:font-semibold [&_b]:text-ink-heading">
          {secondLine}
        </span>
      )}
      {progressPercent !== undefined && (
        <span className="sr-only">
          {t('shelf.percentRead', { percent: Math.round(progressPercent) })}
        </span>
      )}
    </>
  );
}
