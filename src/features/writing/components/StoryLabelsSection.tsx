/**
 * StoryLabelsSection: "Rating and labels" on the new story form (step 5) and in story settings
 * (story S1-E3-06), as board D07 draws the box since NEWLOOK-7a.
 *
 * Board values, top to bottom, each part under a hairline: "Rating" as a row (the note that
 * changes with the choice at the left; the small segmented track and an "i" that explains the
 * ratings and the rule above every rating at the right), then, for 16+ and 18+, why
 * (RatingReasons; SPONSORS-f); "Labels" with the Fan fiction, Parody and "Deals with
 * abuse or coercion" tick boxes and the content note, because a story with that theme must be
 * 16+ or 18+ and carry a note (17 Oct 2026, 10:36; CLAUDE.md rule 18); "Did you use AI?" as a
 * row with a drop-down. Rating and AI are required: on the new story form they start empty. A
 * writer picks from three ratings (S1-E3-15) and sees only the ones their age allows: Everyone under
 * 16, and Adult only from 18 (useRatingsIMayGive; Robert, 2 Nov and 22 Dec 2026). A rating the story already has stays
 * visible while it is chosen.
 * Who uses it: NewStoryPage and StorySettingsPage. The database checks the same rules again
 * (check_story_labels(); architecture 1.1, principle 3). What it calls: SettingsRow,
 * CompactSegments, InfoTooltip, Select, LabelCheckbox, Textarea, RatingReasons.
 */
import { useTranslation } from 'react-i18next';

import { CompactSegments } from '@/components/ui/CompactSegments';
import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { Select } from '@/components/ui/Select';
import { Textarea } from '@/components/ui/Textarea';
import {
  aiDisclosures,
  isForEveryone,
  MAXIMUM_CONTENT_NOTE_LENGTH,
  ratingChoicesFor,
  ratingMinimumAge,
  ratingsWithReasons,
  type AiDisclosure,
  type StoryRating,
} from '@/schemas/story';
import { waitingTextLanguage } from '@/lib/waiting-texts';

import type { SetStoryAnswer, StoryAnswers, StoryFieldErrors } from '../hooks/storyAnswers';
import { useRatingsIMayGive } from '../hooks/useRatingsIMayGive';
import { settingsRowHintId } from '../lib/settingsRowIds';

import { FormSection } from './FormSection';
import { LabelCheckbox } from './LabelCheckbox';
import { RatingReasons } from './RatingReasons';
import { SettingsRow } from './SettingsRow';

/** What the section needs. */
export interface StoryLabelsSectionProps {
  answers: StoryAnswers;
  errors: StoryFieldErrors;
  set: SetStoryAnswer;
}

/** The drop-down's value while no AI answer is picked yet (the new story form). */
const notPicked = '';

/** "Labels": the three tick boxes and the content note. */
function LabelTicks({ answers, errors, set }: StoryLabelsSectionProps) {
  const { t } = useTranslation('writing');
  return (
    <div className="flex flex-col gap-3">
      <span className="type-label font-semibold text-ink-heading">{t('labels.heading')}</span>
      <LabelCheckbox
        id="story-fan-fiction"
        label={t('labels.fanFiction')}
        isChecked={answers.isFanFiction}
        onChange={(isChecked) => set('isFanFiction', isChecked)}
      />
      <LabelCheckbox
        id="story-parody"
        label={t('labels.parody')}
        isChecked={answers.isParody}
        onChange={(isChecked) => set('isParody', isChecked)}
      />
      <LabelCheckbox
        id="story-abuse"
        label={t('labels.abuseWithNeeds')}
        isChecked={answers.dealsWithAbuseOrCoercion}
        onChange={(isChecked) => set('dealsWithAbuseOrCoercion', isChecked)}
      />
      <Textarea
        id="story-content-note"
        label={t('labels.contentNote')}
        rows={2}
        maxLength={MAXIMUM_CONTENT_NOTE_LENGTH}
        value={answers.contentNote}
        onChange={(event) => set('contentNote', event.target.value)}
        aria-invalid={errors.contentNote === undefined ? undefined : true}
        hint={
          errors.contentNote === undefined
            ? t('labels.contentNoteHint', {
                count: answers.contentNote.length,
                max: MAXIMUM_CONTENT_NOTE_LENGTH,
              })
            : t(errors.contentNote, { max: MAXIMUM_CONTENT_NOTE_LENGTH })
        }
      />
    </div>
  );
}

/**
 * Sets the rating and keeps the reasons in step: below 16+ there are none, and 18+ picked with
 * nothing ticked starts on "Sexual content", the usual reason, so network ads stay off until the
 * writer says otherwise (the safer default; SPONSORS-f).
 *
 * @param rating - the segment picked
 * @param answers - the form's answers now
 * @param set - changes one answer
 */
function chooseRating(rating: StoryRating, answers: StoryAnswers, set: SetStoryAnswer) {
  set('rating', rating);
  if (!ratingsWithReasons.includes(rating)) {
    set('ratingReasons', []);
    return;
  }
  if (rating === '18_plus' && answers.ratingReasons.length === 0) {
    set('ratingReasons', ['sexual_content']);
  }
}

/**
 * The line under "Rating": who the choice keeps out, or the error when none is picked.
 *
 * @returns the line
 */
function useRatingNote({ answers, errors }: Pick<StoryLabelsSectionProps, 'answers' | 'errors'>) {
  const { t } = useTranslation('writing');
  const { limit } = useRatingsIMayGive();
  if (errors.rating !== undefined) {
    return <span className="text-destructive">{t(errors.rating)}</span>;
  }
  // The note follows the choice: before a pick it only says readers see the rating (S1-E3-23), then
  // Everyone says anyone can read it and the rest say who is kept out.
  const chosen = answers.rating;
  let note = t('settingsNav.ratingHint');
  if (chosen !== null) {
    note = isForEveryone(chosen)
      ? t('labels.ratingNoteAllAges')
      : t('labels.ratingNoteHidden', { age: ratingMinimumAge[chosen] });
  }
  // A writer under 16 sees only Everyone (Robert, 2 Nov 2026; bundle ADMIN-2, part e1),
  // and one under 18 no Adult (Robert, 22 Dec 2026; ADULT-18a).
  if (limit === null) return note;
  return `${note} ${t(limit === 'under_16' ? 'labels.ratingUnderSixteen' : 'labels.ratingUnderEighteen')}`;
}

/**
 * The line under the rating while Adult is picked: the apps never show an Adult story to readers
 * (S1-E5-58), so a writer doesn't count on readers there.
 *
 * @returns the line, marked as English while it waits for its translation
 */
function NotInAppsLine() {
  const { t, i18n } = useTranslation('writing');
  return (
    <span className="block" lang={waitingTextLanguage('writing:adultInApps.line', i18n.language)}>
      {t('adultInApps.line')}
    </span>
  );
}

/** The rating row with its "i", and the reasons for 16+ and 18+. */
function RatingChoice({ answers, errors, set }: StoryLabelsSectionProps) {
  const { t } = useTranslation('writing');
  const { ratings: allowedRatings } = useRatingsIMayGive();
  const chosen = answers.rating;
  // The story's rating as it is stays in the row, or nothing would look chosen.
  const ratings = ratingChoicesFor(chosen).filter(
    (rating) => rating === chosen || allowedRatings.includes(rating),
  );
  const note = useRatingNote({ answers, errors });
  // The "i" says who can read each rating the writer may pick and what it can hold, in the words of
  // the Community guidelines (S1-E3-15), then the rule above every rating (16 Oct 2026; Q17).
  const tooltipText = [
    ...ratings.map(
      (rating) =>
        `${t(`rating.${rating}`)}: ${t(`labels.guide.${rating}.who`)}. ${t(`labels.guide.${rating}.what`)}`,
    ),
    t('labels.guideRule'),
  ].join(' ');
  return (
    // data-invalid: a refused "Create" in the new story form comes here (useWizardArrival, S1-E3-19).
    <div
      data-invalid={errors.rating === undefined ? undefined : true}
      className="flex flex-col gap-3"
    >
      <SettingsRow
        id="story-rating"
        label={`${t('labels.rating')} ${t('labels.required')}`}
        hint={
          <>
            {note}
            {chosen === '18_plus' && <NotInAppsLine />}
          </>
        }
      >
        <CompactSegments<string>
          legend={`${t('labels.rating')} ${t('labels.required')}`}
          name="story-rating"
          options={ratings.map((rating) => ({ value: rating, label: t(`rating.${rating}`) }))}
          value={chosen ?? ''}
          onChange={(value) => chooseRating(value as StoryRating, answers, set)}
        />
        <InfoTooltip
          tooltipId="story-rating-explained"
          buttonLabel={t('labels.ratingExplained')}
          text={tooltipText}
        />
      </SettingsRow>
      <RatingReasons answers={answers} errors={errors} set={set} />
    </div>
  );
}

/** "Did you use AI?": a row with a drop-down, empty on the new story form until picked. */
function AiChoice({ answers, errors, set }: StoryLabelsSectionProps) {
  const { t } = useTranslation('writing');
  const hint =
    errors.aiDisclosure === undefined ? (
      t('labels.aiHint')
    ) : (
      <span className="text-destructive">{t(errors.aiDisclosure)}</span>
    );
  // Step 1: a "Choose" line first while nothing is picked, so nothing is chosen for the writer.
  const options: { value: string; label: string }[] = aiDisclosures.map((answer) => ({
    value: answer,
    label: t(`aiDisclosure.${answer}`),
  }));
  if (answers.aiDisclosure === null) {
    options.unshift({ value: notPicked, label: t('labels.choose') });
  }
  return (
    <SettingsRow id="story-ai" label={`${t('labels.ai')} ${t('labels.required')}`} hint={hint}>
      <Select
        id="story-ai-select"
        label={`${t('labels.ai')} ${t('labels.required')}`}
        options={options}
        value={answers.aiDisclosure ?? notPicked}
        onChange={(value) => {
          // Step 2: only a real answer is kept; the "Choose" line is not one.
          const picked = aiDisclosures.find((answer) => answer === value);
          if (picked !== undefined) set('aiDisclosure', picked as AiDisclosure);
        }}
        placement="form"
        descriptionId={settingsRowHintId('story-ai')}
        isInvalid={errors.aiDisclosure !== undefined}
      />
    </SettingsRow>
  );
}

/**
 * Renders the section.
 *
 * @returns the fieldset
 */
export function StoryLabelsSection({ answers, errors, set }: StoryLabelsSectionProps) {
  const { t } = useTranslation('writing');
  return (
    <FormSection legend={t('settingsNav.rating')}>
      <RatingChoice answers={answers} errors={errors} set={set} />
      <LabelTicks answers={answers} errors={errors} set={set} />
      <AiChoice answers={answers} errors={errors} set={set} />
    </FormSection>
  );
}
