/**
 * CategoryTagsSection: "Category and tags" (story S1-E3-01; board NewStory 4.2, section 2).
 *
 * Board values (D07, NEWLOOK-7a): "Category" as a row with a drop-down of the four forms
 * (decided 16 Oct 2026, Q52; FORMS-1, Robert, 27 Nov 2026: essays and folk tales are tags, not
 * forms) and the line "Fiction. Changing it keeps what was typed."; then the genres, up to three
 * bookshop genres picked by typing (S1-E3-01; Robert, 26 Nov 2026); then the tag box with "n of
 * 10 tags"; then "Set in", up to five countries the story takes place in (CALM-9). The category
 * stays the broad choice; a genre sits beside it. A hairline separates each part (the box's
 * rule in StorySettingsBox).
 * Who uses it: StorySettingsPage (the new story wizard picks the category on its own step).
 */
import { useTranslation } from 'react-i18next';

import { Select } from '@/components/ui/Select';

import type { StoryCategory } from '../api/stories';
import type { SetStoryAnswer, StoryAnswers, StoryFieldErrors } from '../hooks/storyAnswers';
import { settingsRowHintId } from '../lib/settingsRowIds';

import { FormSection } from './FormSection';
import { GenrePickerField } from './GenrePickerField';
import { MoodPickerField } from './MoodPickerField';
import { MoodTagHint } from './MoodTagHint';
import { SetInCountriesField } from './SetInCountriesField';
import { SettingsRow } from './SettingsRow';
import { TagInput } from './TagInput';

/** What the section needs. */
export interface CategoryTagsSectionProps {
  answers: StoryAnswers;
  errors: StoryFieldErrors;
  categories: StoryCategory[];
  set: SetStoryAnswer;
}

/**
 * "Category" as board D07's row: the chosen category and what changing it does at the left
 * ("Fiction. Changing it keeps what was typed."), the drop-down at the right.
 *
 * @returns the row
 */
function CategoryRow({ answers, errors, categories, set }: CategoryTagsSectionProps) {
  const { t } = useTranslation('writing');
  const nameOf = (slug: string) => t(`categories.${slug}`, { defaultValue: slug });
  const hint =
    errors.categorySlug === undefined ? (
      t('newStory.categoryRowHint', { category: nameOf(answers.categorySlug) })
    ) : (
      <span className="text-destructive">{t(errors.categorySlug)}</span>
    );
  return (
    <SettingsRow id="story-category" label={t('newStory.category')} hint={hint}>
      <Select
        id="story-category-select"
        label={t('newStory.category')}
        options={categories.map((category) => ({
          value: category.slug,
          label: nameOf(category.slug),
        }))}
        value={answers.categorySlug}
        onChange={(value) => set('categorySlug', value)}
        placement="form"
        descriptionId={settingsRowHintId('story-category')}
      />
    </SettingsRow>
  );
}

/**
 * Renders the section: Category, Genres, Moods (MOODS-1), Tags and Set in.
 *
 * @returns the fieldset
 */
export function CategoryTagsSection({
  answers,
  errors,
  categories,
  set,
}: CategoryTagsSectionProps) {
  const { t } = useTranslation('writing');
  return (
    <FormSection legend={t('newStory.categoryAndTags')}>
      <CategoryRow answers={answers} errors={errors} categories={categories} set={set} />
      <GenrePickerField
        genreSlugs={answers.genreSlugs}
        onChange={(genreSlugs) => set('genreSlugs', genreSlugs)}
        rating={answers.rating}
        errorMessage={errors.genreSlugs === undefined ? undefined : t(errors.genreSlugs)}
      />
      <MoodPickerField
        moodSlugs={answers.moodSlugs}
        onChange={(moodSlugs) => set('moodSlugs', moodSlugs)}
        errorMessage={errors.moodSlugs === undefined ? undefined : t(errors.moodSlugs)}
      />
      <TagInput
        tags={answers.tags}
        onChange={(tags) => set('tags', tags)}
        errorMessage={errors.tags === undefined ? undefined : t(errors.tags)}
      />
      {/* MOODHINT-1: a tag that names a mood ("#trist") offers to tick it. */}
      <MoodTagHint
        tags={answers.tags}
        moodSlugs={answers.moodSlugs}
        onChange={(moodSlugs) => set('moodSlugs', moodSlugs)}
      />
      <SetInCountriesField
        countries={answers.setInCountries}
        onChange={(countries) => set('setInCountries', countries)}
        errorMessage={errors.setInCountries === undefined ? undefined : t(errors.setInCountries)}
      />
    </FormSection>
  );
}
