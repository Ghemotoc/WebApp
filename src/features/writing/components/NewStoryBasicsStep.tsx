/**
 * NewStoryBasicsStep: step 2 of a new story, "The basics" (NEWLOOK-7a, board D02), or "The book"
 * for a book of poems (board D17).
 *
 * In order: the title, the blurb (required since NEWLOOK-7a: "Write a blurb to go on"), the
 * genres with five suggestions, the moods (MOODS-1), the tags with their suggestions, then "Set in". A book of poems
 * names its fields for a book ("Title of the book", "About the poems"), has no genres and no "Set
 * in", and ends with the line saying every part of it is a poem. The category and the language
 * were step 1 (NewStoryCategoryStep).
 * Who shows it: useNewStorySteps, as the wizard's second step. What it calls: TextInput, Textarea,
 * GenrePickerField, MoodPickerField, TagInput and SetInCountriesField, the same fields story settings uses.
 */
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Textarea } from '@/components/ui/Textarea';
import { TextInput } from '@/components/ui/TextInput';
import { MAXIMUM_BLURB_LENGTH, MAXIMUM_TITLE_LENGTH } from '@/schemas/story';

import type { SetStoryAnswer, StoryAnswers, StoryFieldErrors } from '../hooks/storyAnswers';

import { GenrePickerField } from './GenrePickerField';
import { MoodPickerField } from './MoodPickerField';
import { MoodTagHint } from './MoodTagHint';
import { SetInCountriesField } from './SetInCountriesField';
import { TagInput } from './TagInput';
import { useTitleLimitHint } from '@/components/ui/titleLimit';

/** What the step needs. */
export interface NewStoryBasicsStepProps {
  answers: StoryAnswers;
  errors: StoryFieldErrors;
  set: SetStoryAnswer;
}

/** The title and the blurb, named for a story or for a book of poems. */
function TitleAndBlurb({ answers, errors, set }: NewStoryBasicsStepProps) {
  const { t } = useTranslation('writing');
  const words = answers.categorySlug === 'poetry' ? 'newStory.poetry' : 'newStory';
  const titleHint = useTitleLimitHint(answers.title, MAXIMUM_TITLE_LENGTH);
  return (
    <>
      <TextInput
        id="story-title"
        label={t(`${words}.title`)}
        value={answers.title}
        maxLength={MAXIMUM_TITLE_LENGTH}
        hint={titleHint}
        autoComplete="off"
        onChange={(event) => set('title', event.target.value)}
        errorMessage={errors.title === undefined ? undefined : t(errors.title)}
      />
      <Textarea
        id="story-blurb"
        label={t(`${words}.blurb`)}
        rows={3}
        maxLength={MAXIMUM_BLURB_LENGTH}
        value={answers.blurb}
        placeholder={answers.categorySlug === 'poetry' ? undefined : t('newStory.blurbPlaceholder')}
        onChange={(event) => set('blurb', event.target.value)}
        errorMessage={errors.blurb === undefined ? undefined : t(errors.blurb)}
        hint={t(`${words}.blurbHint`, { count: answers.blurb.length, max: MAXIMUM_BLURB_LENGTH })}
      />
    </>
  );
}

/**
 * Renders the step.
 *
 * @returns the heading and the fields
 */
export function NewStoryBasicsStep({ answers, errors, set }: NewStoryBasicsStepProps) {
  const { t } = useTranslation('writing');
  const isPoetry = answers.categorySlug === 'poetry';
  return (
    <section className="flex max-w-[62ch] flex-col gap-4">
      <h2 className="m-0 type-heading text-ink-heading">
        {t(isPoetry ? 'newStory.steps.book' : 'newStory.steps.basics')}
      </h2>
      <TitleAndBlurb answers={answers} errors={errors} set={set} />
      {/* Board D17: a book of poems has no bookshop genre and no "Set in". */}
      {!isPoetry && (
        <GenrePickerField
          genreSlugs={answers.genreSlugs}
          onChange={(genreSlugs) => set('genreSlugs', genreSlugs)}
          rating={answers.rating}
          errorMessage={errors.genreSlugs === undefined ? undefined : t(errors.genreSlugs)}
        />
      )}
      {/* MOODS-1: every form has moods, poems too ("sad poems"). */}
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
      {!isPoetry && (
        <SetInCountriesField
          countries={answers.setInCountries}
          onChange={(countries) => set('setInCountries', countries)}
          errorMessage={errors.setInCountries === undefined ? undefined : t(errors.setInCountries)}
        />
      )}
      {isPoetry && (
        <p className="m-0 inline-flex items-center gap-2 type-meta">
          <ActionIcon name="poetry" size={16} className="shrink-0" />
          {t('newStory.poetry.note')}
        </p>
      )}
    </section>
  );
}
