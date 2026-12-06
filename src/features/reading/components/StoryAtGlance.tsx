/**
 * StoryAtGlance: the story page's left column under the cover (NEWLOOK-5a; board B01 `.scols
 * .left`): the numbers as a label and value list (Chapters, Reads, Likes, Updates), then three
 * small links, Share in the link colour and Report and Block in the meta colour.
 *
 * "Readers" on the board counts people; the platform keeps daily read totals only, never who read
 * (architecture 1.6, `chapter_reads`), so the row says Reads (docs/board-fixes.md, "B01 numbers").
 * Updates names the weekday the chapters come out on (lib/updateRhythm.ts), or the last chapter's
 * date when there is no rhythm. Block is the writer's, for a signed-in reader of someone else's
 * story; a classic's author has no account to block.
 * Who shows it: StoryPage. What it calls: StoryShareButton, ReportButton, BlockDialog.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { BlockDialog } from '@/features/people/components/BlockDialog';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { StoryShareButton } from '@/features/sharing/components/StoryShareButton';
import { formatLocalShortDate } from '@/lib/local-time';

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
    return { label: t('storyPage.updatesLabel'), value: t(`storyPage.updatesOn.${weekday}`) };
  }
  if (story.lastChapterPublishedAt === null) return null;
  const date = formatLocalShortDate(new Date(story.lastChapterPublishedAt), i18n.language);
  return { label: t('storyPage.lastUpdateLabel'), value: date };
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
  return (
    // A dl has no role a name can sit on, so a named group holds it ("Story numbers"); a role on
    // the dl itself would break its terms and values for screen readers (axe `dlitem`).
    <div role="group" aria-label={t('storyPage.statsLabel')}>
      <dl className="m-0 grid">
        <GlanceRow label={t('storyPage.chaptersHeading')} value={whole.format(published)} />
        <GlanceRow label={t('storyPage.readsLabel')} value={whole.format(story.stats.reads)} />
        <GlanceRow label={t('storyPage.likesLabel')} value={whole.format(story.stats.likes)} />
        {updates !== null && <GlanceRow label={updates.label} value={updates.value} />}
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
