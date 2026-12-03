/**
 * GuideReviewBox: where a guide draft stands in the review, and Approve or Send back for someone
 * who didn't write it (story GUIDES-4 criterion 1; staff board S11).
 *
 * The author never approves their own guide: they see that someone else reviews it. A draft is
 * sent back only with a note saying what to change; the database refuses an empty one too.
 * Who shows it: GuideEditorPanel, for a guide with a draft. What it calls: the editor's act().
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Textarea } from '@/components/ui/Textarea';

import type { GuideEditorState } from '../../hooks/useGuideEditor';
import type { GuideEditorEntry } from '../../lib/guideEditorLists';

/** What the box needs. */
interface GuideReviewBoxProps {
  entry: GuideEditorEntry;
  /** The signed-in person, to tell whether they wrote the draft or asked for the review. */
  myUserId: string | null;
  state: GuideEditorState;
}

/**
 * Approve, or a note and Send back.
 *
 * @returns the reviewer's controls
 */
function ReviewControls({ versionId, state }: { versionId: string; state: GuideEditorState }) {
  const { t } = useTranslation('guidesAdmin');
  const [note, setNote] = useState('');
  return (
    <div className="flex flex-col gap-3">
      <Textarea
        id="guide-review-note"
        label={t('review.note')}
        rows={3}
        maxLength={1000}
        value={note}
        onChange={(event) => setNote(event.target.value)}
      />
      <div className="flex flex-wrap gap-3">
        <Button
          disabled={state.isActing}
          onClick={() => void state.act({ kind: 'approve', versionId })}
        >
          {t('review.approve')}
        </Button>
        <Button
          variant="secondary"
          disabled={state.isActing}
          onClick={() => void state.act({ kind: 'sendBack', versionId, note })}
        >
          {t('review.sendBack')}
        </Button>
      </div>
    </div>
  );
}

/**
 * Whether the signed-in person wrote the draft or asked for its review.
 *
 * @returns true when they may not approve it
 */
function isOwnDraft(entry: GuideEditorEntry, myUserId: string | null): boolean {
  if (myUserId === null || entry.review === null) return false;
  return [entry.review.askedBy, entry.draftSavedBy].includes(myUserId);
}

/**
 * What the box says, or the reviewer's controls.
 *
 * @returns the box's content
 */
function ReviewContent({ entry, myUserId, state }: GuideReviewBoxProps) {
  const { t } = useTranslation('guidesAdmin');
  const review = entry.review;
  const draftId = entry.versions.draft?.id ?? '';
  if (review?.state === 'approved')
    return <p className="m-0 text-ink-muted">{t('review.approved')}</p>;
  if (review?.state === 'sent_back') {
    return (
      <p className="m-0 text-ink-muted">{t('review.sentBack', { note: review.noteText ?? '' })}</p>
    );
  }
  // Waiting: the author, or whoever asked, waits for someone else (GUIDES-4 criterion 1).
  if (isOwnDraft(entry, myUserId))
    return <p className="m-0 text-ink-muted">{t('review.ownGuide')}</p>;
  return <ReviewControls versionId={draftId} state={state} />;
}

/**
 * Renders the box, or nothing when the draft has no review.
 *
 * @returns the review section
 */
export function GuideReviewBox(props: GuideReviewBoxProps) {
  const { t } = useTranslation('guidesAdmin');
  if (props.entry.review === null || props.entry.versions.draft === null) return null;
  return (
    <section
      aria-labelledby="guide-review-heading"
      className="flex flex-col gap-3 rounded-card border border-border bg-surface p-6"
    >
      <h3 id="guide-review-heading" className="m-0 type-subheading text-ink-heading">
        {t('review.heading')}
      </h3>
      <ReviewContent {...props} />
    </section>
  );
}
