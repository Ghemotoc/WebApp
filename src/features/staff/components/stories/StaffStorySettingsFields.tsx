/**
 * StaffStorySettingsFields: the settings staff may change on a story, as form fields (bundle
 * ADMIN-2, part b1; story S1-E11-08; board AdminStory 8.11): rating, finished or ongoing,
 * category, language, comments, the three content labels and the tags; since SPONSORS-f also why
 * a Young Adult or Adult story has its rating (StaffRatingReasons).
 *
 * Never the title, blurb, content note or a chapter's words: those are the writer's (Q14). The
 * labels use the writer's own words from the writing namespace, so staff and writers see the same.
 * Who shows it: StaffStorySettingsForm. What it calls: useStoryFormOptions for the categories and
 * the languages (any language of the world since S1-E3-01).
 */
import { useTranslation } from 'react-i18next';

import { Select } from '@/components/ui/Select';
import { TextInput } from '@/components/ui/TextInput';
import { LabelCheckbox } from '@/features/writing/components/LabelCheckbox';
import { LanguagePicker } from '@/features/writing/components/LanguagePicker';
import { useStoryFormOptions } from '@/features/writing/hooks/useStoryFormOptions';
import { ratingChoicesFor } from '@/schemas/story';

import type { StaffStorySettings } from '../../api/staffStories';
import { useStaffStoryWords } from '../../hooks/useStaffStoryWords';

import { StaffRatingReasons } from './StaffRatingReasons';

/** What the fields need. */
export interface StaffStorySettingsFieldsProps {
  settings: StaffStorySettings;
  onChange: (settings: StaffStorySettings) => void;
  /** The tags as staff type them, comma separated. */
  typedTags: string;
  onTypedTagsChange: (typed: string) => void;
}

/**
 * The rating and whether the story is finished.
 *
 * @returns the two drop-downs
 */
function RatingAndStatus({
  settings,
  onChange,
}: Pick<StaffStorySettingsFieldsProps, 'settings' | 'onChange'>) {
  const { t } = useTranslation('staff');
  const { t: tWriting } = useTranslation('writing');
  const words = useStaffStoryWords();
  // A story saved as 13_plus keeps that value under the name Everyone (S1-E3-15).
  const ratings = ratingChoicesFor(settings.rating);
  return (
    <>
      <Select
        id="story-settings-rating"
        label={t('stories.columns.rating')}
        isLabelVisible
        placement="form"
        value={settings.rating}
        onChange={(value) =>
          onChange({
            ...settings,
            rating: ratings.find((rating) => rating === value) ?? settings.rating,
          })
        }
        options={ratings.map((rating) => ({
          value: rating,
          label: words.rating(rating),
        }))}
      />
      <Select
        id="story-settings-completion"
        label={tWriting('status.label')}
        isLabelVisible
        placement="form"
        value={settings.completionStatus}
        onChange={(value) =>
          onChange({
            ...settings,
            completionStatus: value === 'completed' ? 'completed' : 'ongoing',
          })
        }
        options={[
          { value: 'ongoing', label: tWriting('status.ongoing') },
          { value: 'completed', label: tWriting('status.completed') },
        ]}
      />
    </>
  );
}

/**
 * The category and the language, from the same lists writers pick from.
 *
 * @returns the two drop-downs
 */
function CategoryAndLanguage({
  settings,
  onChange,
}: Pick<StaffStorySettingsFieldsProps, 'settings' | 'onChange'>) {
  const { t } = useTranslation('staff');
  const words = useStaffStoryWords();
  const { categories, languages } = useStoryFormOptions();
  return (
    <>
      <Select
        id="story-settings-category"
        label={t('stories.columns.category')}
        isLabelVisible
        placement="form"
        value={settings.categorySlug ?? ''}
        onChange={(value) => onChange({ ...settings, categorySlug: value })}
        options={categories.map((category) => ({
          value: category.slug,
          label: words.category(category.slug),
        }))}
      />
      {/* RTL-2: any of 7,863 languages, typed like the writer's own field. */}
      <LanguagePicker
        id="story-settings-language"
        label={t('stories.languageLabel')}
        choices={languages}
        value={settings.languageCode}
        onChange={(code) => onChange({ ...settings, languageCode: code })}
      />
    </>
  );
}

/**
 * The tick boxes: comments and the three content labels.
 *
 * @returns the tick boxes
 */
function SettingsTicks({
  settings,
  onChange,
}: Pick<StaffStorySettingsFieldsProps, 'settings' | 'onChange'>) {
  const { t } = useTranslation('staff');
  const { t: tWriting } = useTranslation('writing');
  return (
    <div className="flex flex-col gap-3">
      <LabelCheckbox
        id="story-settings-comments"
        label={t('stories.change.commentsOn')}
        hint={t('stories.change.commentsHint')}
        isChecked={settings.commentsEnabled}
        onChange={(isChecked) => onChange({ ...settings, commentsEnabled: isChecked })}
      />
      <LabelCheckbox
        id="story-settings-fan-fiction"
        label={tWriting('labels.fanFiction')}
        hint={tWriting('labels.fanFictionHint')}
        isChecked={settings.isFanFiction}
        onChange={(isChecked) => onChange({ ...settings, isFanFiction: isChecked })}
      />
      <LabelCheckbox
        id="story-settings-parody"
        label={tWriting('labels.parody')}
        hint={tWriting('labels.parodyHint')}
        isChecked={settings.isParody}
        onChange={(isChecked) => onChange({ ...settings, isParody: isChecked })}
      />
      <LabelCheckbox
        id="story-settings-abuse"
        label={tWriting('labels.abuse')}
        hint={t('stories.change.abuseHint')}
        isChecked={settings.dealsWithAbuseOrCoercion}
        onChange={(isChecked) => onChange({ ...settings, dealsWithAbuseOrCoercion: isChecked })}
      />
    </div>
  );
}

/**
 * Renders every field.
 *
 * @returns the drop-downs, the tick boxes and the tags
 */
export function StaffStorySettingsFields(props: StaffStorySettingsFieldsProps) {
  const { t } = useTranslation('staff');
  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap gap-4">
        <RatingAndStatus settings={props.settings} onChange={props.onChange} />
        <CategoryAndLanguage settings={props.settings} onChange={props.onChange} />
      </div>
      <StaffRatingReasons settings={props.settings} onChange={props.onChange} />
      <SettingsTicks settings={props.settings} onChange={props.onChange} />
      <TextInput
        id="story-settings-tags"
        label={t('stories.change.tagsLabel')}
        hint={t('stories.change.tagsHint')}
        value={props.typedTags}
        onChange={(event) => props.onTypedTagsChange(event.target.value)}
      />
    </div>
  );
}
