/**
 * StoryListReaderChoices: "Ratings up to", Length and "Leave out" in the Filter and sort panel of
 * a See all, category or tag page (user story 1.5, board A05-ReadList; a follow-up of BOOKS-A05).
 *
 * - "Ratings up to" keeps stories no higher than the rating picked; "Suitable for age" keeps every
 *   rating the reader's age allows. A rating above their age never shows whatever is picked,
 *   because the database applies that rule first (CLAUDE.md rule 18), which the hint says.
 * - Length keeps stories under 10 readable chapters or with 10 or more (as on the search, user
 *   story 1.8).
 * - "Leave out" is one chip per reason a story can be 16+ or 18+ (SPONSORS-f); a pressed chip
 *   leaves those stories out. The chips show the tick and aria-pressed, never colour alone.
 * The database does the filtering (browse_stories(): highest_rating, story_length and
 * left_out_labels), so the count and the pages stay right.
 * Who uses it: StoryListFilters (FilterFields).
 * What it calls: Select, SegmentedControl and Chip; the parent applies the new request.
 */
import { useId } from 'react';
import { useTranslation } from 'react-i18next';

import { Chip } from '@/components/ui/Chip';
import { FactTip } from '@/components/ui/FactTip';
import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { Select } from '@/components/ui/Select';
import { isForEveryone, ratingChoices, storyRatingReasons } from '@/schemas/storyRatings';

import { storyLengths, type ListRequest, type StoryLength } from '../api/storyLists';
import { toggledLabels } from '../lib/leftOutLabels';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/** What the choices need. */
export interface StoryListReaderChoicesProps {
  request: ListRequest;
  onChange: (request: ListRequest) => void;
}

/** The value the drop-down and the segments use for "no filter". */
const anyValue = '';

/**
 * The ratings a reader may cap a list at: every rating but Adult, which is the same as no cap.
 */
const cappableRatings = ratingChoices.filter((rating) => rating !== '18_plus');

/**
 * The "Ratings up to" drop-down, with its hint.
 *
 * @returns the drop-down and the hint under it
 */
function HighestRatingSelect({ request, onChange }: StoryListReaderChoicesProps) {
  const { t } = useDiscoveryTranslation();
  const { t: tWriting } = useTranslation('writing');
  const hintId = useId();
  const options = [
    { value: anyValue, label: t('seeAll.upToMyAge') },
    ...cappableRatings.map((rating) => ({ value: rating, label: tWriting(`rating.${rating}`) })),
  ];
  // An old address with ?upto=13_plus shows Everyone, which finds the same stories (S1-E3-15).
  const cap = request.highestRating ?? null;
  const shownRating = cap !== null && isForEveryone(cap) ? 'all_ages' : (cap ?? anyValue);
  return (
    <div className="flex flex-col gap-2">
      <Select
        id="story-list-highest-rating"
        label={t('seeAll.ratingUpTo')}
        isLabelVisible
        options={options}
        value={shownRating}
        descriptionId={hintId}
        onChange={(value) => {
          // Step 1: only a known rating becomes a cap; "Suitable for age" clears it.
          const highestRating = cappableRatings.find((rating) => rating === value) ?? null;
          onChange({ ...request, highestRating });
        }}
      />
      {/* "Hidden by age" with the rule in the i; the drop-down points at the tip (Version 41, A05). */}
      <FactTip
        className="text-ink-muted"
        tooltipId={hintId}
        fact={t('seeAll.ratingHiddenFact')}
        text={t('seeAll.ratingSentence')}
        buttonLabel={t('seeAll.ratingHiddenTipLabel')}
      />
    </div>
  );
}

/**
 * Length: any, under 10 chapters, or 10 or more.
 *
 * @returns the segmented control
 */
function LengthSegments({ request, onChange }: StoryListReaderChoicesProps) {
  const { t } = useDiscoveryTranslation();
  const options = [
    { value: anyValue, label: t('seeAll.anyLength') },
    ...storyLengths.map((length) => ({ value: length, label: t(`seeAll.lengths.${length}`) })),
  ];
  return (
    <SegmentedControl
      legend={t('seeAll.length')}
      name="story-list-length"
      options={options}
      value={request.storyLength ?? anyValue}
      onChange={(value) => {
        const storyLength: StoryLength | null =
          storyLengths.find((length) => length === value) ?? null;
        onChange({ ...request, storyLength });
      }}
    />
  );
}

/**
 * "Leave out": one chip per reason for a 16+ or 18+ rating.
 *
 * @returns the group of chips
 */
function LeaveOutChips({ request, onChange }: StoryListReaderChoicesProps) {
  const { t } = useDiscoveryTranslation();
  const { t: tWriting } = useTranslation('writing');
  const legendId = useId();
  const hintId = useId();
  const leftOut = request.leftOutLabels ?? [];
  return (
    <fieldset className="m-0 flex flex-col gap-3 border-0 p-0" aria-describedby={hintId}>
      <legend id={legendId} className="mb-3 p-0 type-label font-semibold text-ink">
        {t('seeAll.leaveOut')}
      </legend>
      <div className="flex flex-wrap gap-2">
        {storyRatingReasons.map((reason) => (
          <Chip
            key={reason}
            isPressed={leftOut.includes(reason)}
            onPressedChange={(isPressed) =>
              onChange({ ...request, leftOutLabels: toggledLabels(leftOut, reason, isPressed) })
            }
          >
            {tWriting(`labels.reasonNames.${reason}`)}
          </Chip>
        ))}
      </div>
      <p id={hintId} className="m-0 type-meta text-ink-muted">
        {t('seeAll.leaveOutHint')}
      </p>
    </fieldset>
  );
}

/**
 * Renders the three choices, top to bottom.
 *
 * @returns the fields
 */
export function StoryListReaderChoices({ request, onChange }: StoryListReaderChoicesProps) {
  return (
    <>
      <HighestRatingSelect request={request} onChange={onChange} />
      <LengthSegments request={request} onChange={onChange} />
      <LeaveOutChips request={request} onChange={onChange} />
    </>
  );
}
