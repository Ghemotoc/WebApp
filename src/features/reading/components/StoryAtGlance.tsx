/**
 * StoryAtGlance: the story page's left column under the cover (NEWLOOK-5a; board B01 `.scols
 * .left`): the numbers as a label and value list (Reads, Likes, Updates), then three small links,
 * Share in the link colour and Report and Block in the meta colour.
 * The chapters and the words stand once, in the line of facts under the writer (StoryFactsLine;
 * S1-E20-02), and a total shows to readers from the first one on.
 *
 * "Readers" on the board counts people; the platform keeps daily read totals only, never who read
 * (architecture 1.6, `chapter_reads`), so the row says Reads (docs/board-fixes.md, "B01 numbers").
 * Updates names the weekday the chapters come out on (lib/updateRhythm.ts), or the last chapter's
 * date when there is no rhythm. A classic has no Updates row; its source stands once, under the blurb (ClassicCredit; S1-E5-44). Block is the writer's, for a signed-in reader of someone else's
 * story; a classic's author has no account to block.
 * Who shows it: StoryPage. What it calls: StoryShareButton, ReportButton and BlockDialog.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { BlockDialog } from '@/features/people/components/BlockDialog';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { StoryShareButton } from '@/features/sharing/components/StoryShareButton';
import { chapterUnitOf, unitContext } from '@/lib/chapter-kinds';
import { formatLocalShortDate } from '@/lib/local-time';
import { hasSome } from '@/lib/publicCounts';

import type { StoryPageData } from '../api/storyPage';
import { sharedStoryOf } from '../lib/sharedStoryOf';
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

/**
 * The numbers list: reads and likes from the first one on, then Updates. The writer sees the
 * exact totals, zero included (S1-E20-02).
 *
 * @returns the description list, or nothing while there is nothing to say
 */
function GlanceNumbers({ story }: { story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  const whole = new Intl.NumberFormat(i18n.language);
  const updates = useUpdatesRow(story);
  const totals = [
    { label: t('storyPage.readsLabel'), count: story.stats.reads },
    { label: t('storyPage.likesLabel'), count: story.stats.likes },
  ].filter(({ count }) => story.isOwner || hasSome(count));
  // A classic is finished, so it has no Updates row (board B21).
  const last = story.writer.classicAuthor === null ? updates : null;
  if (totals.length === 0 && last === null) return null;
  return (
    // A dl has no role a name can sit on, so a named group holds it ("Story numbers"); a role on
    // the dl itself would break its terms and values for screen readers (axe `dlitem`).
    <div role="group" aria-label={t('storyPage.statsLabel')}>
      <dl className="m-0 grid">
        {totals.map(({ label, count }) => (
          <GlanceRow key={label} label={label} value={whole.format(count)} />
        ))}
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
