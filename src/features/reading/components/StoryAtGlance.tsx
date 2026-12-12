/**
 * StoryAtGlance: the story page's left column under the cover (NEWLOOK-5a; board B01 `.scols
 * .left`): the numbers as a label and value list (Chapters, Words, Reads, Likes, Updates), then three
 * small links, Share in the link colour and Report and Block in the meta colour.
 * Words follows Chapters (V85, Robert, 12 Dec 2026; board B01): the published chapters' words,
 * written the language's way ("32,400", "32.400"), left out while a chapter has no count yet so
 * the total is never too small (publishedWordTotal).
 *
 * "Readers" on the board counts people; the platform keeps daily read totals only, never who read
 * (architecture 1.6, `chapter_reads`), so the row says Reads (docs/board-fixes.md, "B01 numbers").
 * Updates names the weekday the chapters come out on (lib/updateRhythm.ts), or the last chapter's
 * date when there is no rhythm. A classic says "In the library 43 of 495" in place of Chapters and
 * "Source Gutenberg" in place of Updates (board B21). Block is the writer's, for a signed-in reader of someone else's
 * story; a classic's author has no account to block.
 * Who shows it: StoryPage. What it calls: StoryShareButton, ReportButton, BlockDialog and
 * publishedWordTotal (lib/storyPageNumbers.ts).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { BlockDialog } from '@/features/people/components/BlockDialog';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { StoryShareButton } from '@/features/sharing/components/StoryShareButton';
import { chapterUnitOf, unitContext } from '@/lib/chapter-kinds';
import { formatLocalShortDate } from '@/lib/local-time';

import type { StoryPageData } from '../api/storyPage';
import { useMissingParts } from '../hooks/useMissingParts';
import { classicSourceShortName } from '../lib/classicCredit';
import { sharedStoryOf } from '../lib/sharedStoryOf';
import { publishedWordTotal } from '../lib/storyPageNumbers';
import { updateWeekday } from '../lib/updateRhythm';

/** One row of the list (kit `.dl`): the label in the meta type, the value semibold on the right. */
function GlanceRow({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex justify-between gap-4 border-b border-border py-2">
      <dt className="type-meta text-ink-muted">{label}</dt>
      <dd className="m-0 text-right font-semibold text-ink">{value}</dd>
    </div>
  );
}

/**
 * The Updates row: "Fridays" when the chapters keep a weekday, else the last chapter's date.
 *
 * @returns the label and value, or null before any chapter is out
 */
function useUpdatesRow(story: StoryPageData): { label: string; value: string } | null {
  const { t, i18n } = useTranslation('reading');
  const dates = story.chapters
    .map((chapter) => chapter.publishedAt)
    .filter((date): date is string => date !== null);
  const weekday = story.completionStatus === 'ongoing' ? updateWeekday(dates) : null;
  if (weekday !== null) {
    const label = t('storyPage.updatesLabel', unitContext(chapterUnitOf(story.categorySlug)));
    return { label, value: t(`storyPage.updatesOn.${weekday}`) };
  }
  if (story.lastChapterPublishedAt === null) return null;
  const date = formatLocalShortDate(new Date(story.lastChapterPublishedAt), i18n.language);
  return { label: t('storyPage.lastUpdateLabel'), value: date };
}

/** A label and value of the list. */
interface GlanceFact {
  label: string;
  value: string;
}

/**
 * A classic's rows (board B21): "In the library 43 of 495" in place of Chapters, and "Source
 * Gutenberg" after Likes; a classic is finished, so it has no Updates row.
 *
 * @param story - the story the page shows
 * @returns the first row and the last row, or null for a writer's own story
 */
function useClassicRows(
  story: StoryPageData,
): { first: GlanceFact; last: GlanceFact | null } | null {
  const { t, i18n } = useTranslation('reading');
  const author = story.writer.classicAuthor;
  // Same cached read as the contents list; an empty list for a writer's own story.
  const missing = useMissingParts(story.slug, author !== null);
  if (author === null) return null;
  // Step 1: the parts in the library, out of the whole work when some are missing.
  const whole = new Intl.NumberFormat(i18n.language);
  const have = story.chapters.filter((chapter) => chapter.status === 'published').length;
  const inLibrary =
    missing.length === 0
      ? whole.format(have)
      : t('storyPage.inLibraryValue', {
          have: whole.format(have),
          count: whole.format(have + missing.length),
        });
  // Step 2: the source's short name, for the three sources we load classics from.
  const source = classicSourceShortName(author.sourceUrl);
  return {
    first: { label: t('storyPage.inLibraryLabel'), value: inLibrary },
    last:
      source === null
        ? null
        : { label: t('storyPage.sourceLabel'), value: t(`classicCredit.sourceName.${source}`) },
  };
}

/**
 * The numbers list.
 *
 * @returns the description list
 */
function GlanceNumbers({ story }: { story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  const whole = new Intl.NumberFormat(i18n.language);
  const published = story.chapters.filter((chapter) => chapter.status === 'published').length;
  const updates = useUpdatesRow(story);
  const classic = useClassicRows(story);
  // A writer's story: Chapters, Words, Reads, Likes and Updates; a classic: In the library,
  // Words, Reads, Likes and Source (boards B01 and B21).
  const first = classic?.first ?? {
    label: t('storyPage.chaptersHeading', unitContext(chapterUnitOf(story.categorySlug))),
    value: whole.format(published),
  };
  const last = classic === null ? updates : classic.last;
  // V85 (board B01): Words after Chapters, a classic's counted from its loaded text too.
  const words = publishedWordTotal(story);
  return (
    // A dl has no role a name can sit on, so a named group holds it ("Story numbers"); a role on
    // the dl itself would break its terms and values for screen readers (axe `dlitem`).
    <div role="group" aria-label={t('storyPage.statsLabel')}>
      <dl className="m-0 grid">
        <GlanceRow label={first.label} value={first.value} />
        {words !== null && (
          <GlanceRow label={t('storyPage.wordsLabel')} value={whole.format(words)} />
        )}
        <GlanceRow label={t('storyPage.readsLabel')} value={whole.format(story.stats.reads)} />
        <GlanceRow label={t('storyPage.likesLabel')} value={whole.format(story.stats.likes)} />
        {last !== null && <GlanceRow label={last.label} value={last.value} />}
      </dl>
    </div>
  );
}

/**
 * Block, as a small meta-coloured text button with its dialog.
 *
 * @returns the button and the dialog
 */
function BlockWriterLink({ handle, name }: { handle: string; name: string }) {
  const { t } = useTranslation('reading');
  const [isOpen, setIsOpen] = useState(false);
  return (
    <>
      <button
        type="button"
        aria-haspopup="dialog"
        onClick={() => setIsOpen(true)}
        className="hit-target type-meta text-ink-muted underline underline-offset-[3px]"
      >
        {t('storyPage.blockWriter')}
        <span className="sr-only"> {name}</span>
      </button>
      <BlockDialog isOpen={isOpen} onClose={() => setIsOpen(false)} handle={handle} />
    </>
  );
}

/**
 * Renders the column.
 *
 * @returns the numbers and the links
 */
export function StoryAtGlance({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { userId } = useSession();
  const isReader = !story.isOwner;
  const canBlock = isReader && userId !== null && story.writer.classicAuthor === null;
  return (
    <div className="flex flex-col gap-4">
      {story.isPublic && <GlanceNumbers story={story} />}
      <div className="relative flex flex-wrap items-center gap-4">
        {story.isPublic && <StoryShareButton story={sharedStoryOf(story)} look="meta" />}
        {/* Report shows only to readers: the owner can't report their own story. Its name reads
            "Report this story"; the board's one word shows. */}
        {isReader && (
          <ReportButton
            itemType="story"
            itemReference={story.id}
            itemLabel={story.title}
            look="meta"
            visibleLabel={t('storyPage.reportShort')}
            screenReaderEnd={t('storyPage.reportShortEnd')}
          />
        )}
        {canBlock && (
          <BlockWriterLink handle={story.writer.handle} name={story.writer.displayName} />
        )}
      </div>
    </div>
  );
}
