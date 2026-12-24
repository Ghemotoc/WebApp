/**
 * StoryShareDialog: "Share this story" on a computer (bundle IDEAS-1, part c; idea
 * IDEA-20261031-11), the whole-story twin of the chapter's ShareDialog (board 3.6 Share).
 *
 * The Share button has already copied the link when this opens; "Copy link" copies it again. The
 * link is the story page's own address, plus the sharer's language when it isn't English (S1-E18-35; no
 * sharer, no tracking). "How the link
 * looks in a chat" copies what the link preview really sends (lib/sharedStory.ts): the cover
 * colour, the title, "by <pen name>" and the blurb; for a Young Adult or Adult story only the title and the
 * rating, as for chapters.
 * "Send in Messages" (bundle GAPS-7, part a) takes a signed-in reader to Messages with the link
 * ready for the chat they pick.
 * Who uses it: StoryShareButton. What it calls: ShareLinkRow, SharePrivacyNote, SendInMessagesLink
 * and SharingModal.
 */
import { useTranslation } from 'react-i18next';

import { ButtonRow } from '@/components/ui/ButtonRow';
import { Button } from '@/components/ui/Button';
import { brand } from '@/config/brand';

import { showsTitleOnly, storyPreviewColour, type SharedStory } from '../lib/sharedStory';
import { storyShareLink } from '../lib/shareLink';

import { SendInMessagesLink } from './SendInMessagesLink';
import { ShareLinkRow } from './ShareLinkRow';
import { SharePrivacyNote } from './SharePrivacyNote';
import { SharingModal } from './SharingModal';

/** What the dialog needs. */
export interface StoryShareDialogProps {
  isOpen: boolean;
  onClose: () => void;
  story: SharedStory;
  /** Whether the Share button's copy worked: true, false, or null when it didn't try. */
  wasCopied: boolean | null;
}

/**
 * The preview's words: the title with the pen name and the blurb, or the title and the rating.
 *
 * @returns the lines under the site's name
 */
function PreviewWords({ story }: { story: SharedStory }) {
  const { t } = useTranslation('sharing');
  const { t: tWriting } = useTranslation('writing');
  if (showsTitleOnly(story.rating)) {
    return (
      <>
        <p className="m-0 type-body font-semibold text-ink-heading">{story.title}</p>
        <p className="m-0 type-body text-ink-muted">{tWriting(`rating.${story.rating}`)}</p>
      </>
    );
  }
  return (
    <>
      <p className="m-0 type-body font-semibold text-ink-heading">
        {t('dialog.previewTitle', { story: story.title, writer: story.writerName })}
      </p>
      {story.blurb !== '' && <p className="m-0 type-body text-ink-muted">{story.blurb}</p>}
    </>
  );
}

/**
 * How the link looks in a chat: the cover colour, the website and the words.
 *
 * @returns the preview card and the note under it
 */
function StoryChatPreview({ story }: { story: SharedStory }) {
  const { t } = useTranslation('sharing');
  const { t: tWriting } = useTranslation('writing');
  return (
    <div className="flex flex-col gap-2">
      <h3 className="m-0 eyebrow">{t('dialog.previewHeading')}</h3>
      <div className="flex gap-3 rounded-field border border-border bg-paper p-4">
        {/* The preview's picture: a plain square in the cover colour, decorative only. */}
        <span
          aria-hidden="true"
          data-testid="story-preview-colour"
          className="size-14 flex-none rounded-field border border-(--swatch-edge)"
          style={{ backgroundColor: storyPreviewColour(story) }}
        />
        <div className="flex min-w-0 flex-col gap-1">
          <p className="m-0 type-meta text-ink-muted">{brand.siteDomain}</p>
          <PreviewWords story={story} />
        </div>
      </div>
      <p className="m-0 type-body text-ink-muted">
        {showsTitleOnly(story.rating)
          ? t('story.titleOnlyNote', { rating: tWriting(`rating.${story.rating}`) })
          : t('story.friendNote')}
      </p>
    </div>
  );
}

/**
 * Renders the dialog.
 *
 * @returns the dialog
 */
export function StoryShareDialog({ isOpen, onClose, story, wasCopied }: StoryShareDialogProps) {
  const { t } = useTranslation('sharing');
  const link = storyShareLink(story.slug);
  return (
    <SharingModal
      isOpen={isOpen}
      onClose={onClose}
      eyebrow={t('dialog.eyebrow')}
      title={t('story.title')}
      description={story.title}
      closeLabel={t('dialog.close')}
    >
      <ShareLinkRow link={link} wasCopied={wasCopied} />
      <SharePrivacyNote text={t('story.privacy')} />
      <div className="flex flex-col gap-2">
        <h3 className="m-0 eyebrow">{t('dialog.otherWays')}</h3>
        <SendInMessagesLink link={link} countedChapter={null} />
        <p className="m-0 type-body text-ink-muted">{t('dialog.deviceNote')}</p>
      </div>
      <StoryChatPreview story={story} />
      <ButtonRow className="border-t border-border pt-4">
        <Button onClick={onClose}>{t('dialog.done')}</Button>
      </ButtonRow>
    </SharingModal>
  );
}
