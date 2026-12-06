/**
 * CommentPauseField: "Pause new comments" in Story settings › Status and comments, straight under
 * "Who can comment" (bundle CALM-8; IDEA-20261109-8; the design handover's Step 4, "Pausing new
 * comments", points 1 to 4).
 *
 * A switch row (board D07, NEWLOOK-7a), off by default, with the line "Comments already posted
 * stay, and reporting still works." Turning it on shows "For how long" (24 hours, 3 days or 7
 * days in the small segmented track; 24 hours chosen) and under it "Paused until Sunday 22
 * November, 18:40." It saves with the form:
 * update_my_story() works out the real end on the database's clock. While a pause runs, the
 * switch is on and the line under it names its end; turning it off ends the pause on save.
 * StoryStatusSection leaves it out when Who can comment is Nobody: there is nothing to pause.
 * The switch is StorySwitch (the shared Switch in a SettingsRow) and "For how long" the shared
 * CompactSegments, a radio group.
 * Who uses it: StoryStatusSection. What it calls: lib/commentPause.ts for what to show, and
 * formatLocalDayAndTime() for the end, in the writer's own local time (CALM-8b): a pause is a
 * length the writer picks, not a time they type, so it reads like the times readers see.
 */
import { useTranslation } from 'react-i18next';

import { CompactSegments } from '@/components/ui/CompactSegments';
import { formatLocalDayAndTime } from '@/lib/local-time';
import {
  commentPauseLengths,
  type CommentPauseChoice,
  type CommentPauseLength,
} from '@/schemas/story';

import { answerAfterToggle, commentPauseView } from '../lib/commentPause';

import { StorySwitch } from './StorySwitch';

/** The id of the line naming the pause's end, which the switch is described by too. */
const endLineId = 'story-comment-pause-end';

/** What the field needs. */
export interface CommentPauseFieldProps {
  /** The pause asked for in this save (StoryAnswers.commentPause), or null for "as saved". */
  answer: CommentPauseChoice | null;
  /** When the story's saved pause ends (MyStory.commentsPausedUntil), or null. */
  pausedUntil: string | null;
  /** Called with the new answer when the writer flips the switch or picks a length. */
  onChange: (answer: CommentPauseChoice | null) => void;
}

/**
 * Renders the switch row and, while the pause is on, "For how long" and the line naming its end.
 *
 * @returns the field
 */
export function CommentPauseField({ answer, pausedUntil, onChange }: CommentPauseFieldProps) {
  const { t, i18n } = useTranslation('writing');
  // Step 1: what the switch shows now: on or off, the length being picked and the end.
  const view = commentPauseView(answer, pausedUntil, new Date());
  const lengthOptions = commentPauseLengths.map((length) => ({
    value: length,
    label: t(`commentPause.lengths.${length}`),
  }));
  return (
    <div className="flex flex-col gap-3">
      {/* Step 2: the row's line says what a pause leaves alone (board D07). */}
      <StorySwitch
        idPrefix="story-comment-pause"
        label={t('commentPause.label')}
        isOn={view.isOn}
        note={t('commentPause.offNote')}
        alsoDescribedBy={view.end === null ? undefined : endLineId}
        onToggle={() => onChange(answerAfterToggle(answer, pausedUntil, new Date()))}
      />
      {/* Step 3: while picking, the lengths in the small segmented track, named above it. */}
      {view.choosing !== null && (
        <div className="flex flex-col gap-2">
          <span aria-hidden="true" className="type-label font-semibold text-ink-heading">
            {t('commentPause.lengthLabel')}
          </span>
          <CompactSegments<CommentPauseLength>
            legend={t('commentPause.lengthLabel')}
            name="story-comment-pause-length"
            options={lengthOptions}
            value={view.choosing}
            onChange={onChange}
          />
        </div>
      )}
      {/* Step 4: while on, when the pause ends, in the writer's own time. */}
      {view.end !== null && (
        <p id={endLineId} className="m-0 max-w-none type-meta text-ink-muted">
          {t('commentPause.until', { when: formatLocalDayAndTime(view.end, i18n.language) })}
        </p>
      )}
    </div>
  );
}
