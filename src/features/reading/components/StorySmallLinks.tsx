/**
 * StorySmallLinks: Share, Report and Block, three small links under the buttons at the top of the
 * story page (S1-E20-13, board R8-StoryPage; before, they stood under the cover with the numbers,
 * which are now in StoryFactsLine).
 *
 * Share shows once the story is out. Report is for readers only: nobody reports a story of their
 * own. Block is for a signed-in reader and a member's story: a classic's author has no account.
 * Who shows it: StoryHeroActions. What it calls: StoryShareButton, ReportButton and BlockDialog.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { BlockDialog } from '@/features/people/components/BlockDialog';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { StoryShareButton } from '@/features/sharing/components/StoryShareButton';

import type { StoryPageData } from '../api/storyPage';
import { sharedStoryOf } from '../lib/sharedStoryOf';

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
 * Renders the links.
 *
 * @param props.story - the story the page shows
 * @returns the row of links
 */
export function StorySmallLinks({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { userId } = useSession();
  const isReader = !story.isOwner;
  const canBlock = isReader && userId !== null && story.writer.classicAuthor === null;
  return (
    <div className="relative flex flex-wrap items-center gap-4 empty:hidden">
      {story.isPublic && <StoryShareButton story={sharedStoryOf(story)} look="meta" />}
      {/* The link's name reads "Report this story"; the board's one word shows. */}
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
      {canBlock && <BlockWriterLink handle={story.writer.handle} name={story.writer.displayName} />}
    </div>
  );
}
