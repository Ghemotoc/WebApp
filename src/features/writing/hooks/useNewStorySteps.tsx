/**
 * useNewStorySteps: the five steps of a new story and which answers each holds (NEWLOOK-7a,
 * boards D16, D02 and D17: "1 Category and language, 2 The basics (The book for poetry), 3 Cover,
 * 4 Who can read it, 5 Labels, rating and AI").
 *
 * Who uses it: NewStoryPage, which shows the open step's fields under NewStoryStepBar. Steps 1
 * and 2 are drawn for the new story only (NewStoryCategoryStep, NewStoryBasicsStep); steps 3 to
 * 5 wrap the same form sections story settings uses, drawn without their own card
 * (InWizardFormSections), under a heading with the step's name (S1-E3-23). Each step says in a few words what it holds once done ("Fiction,
 * English").
 * What it calls: the step and form sections, lib/setInCountries.ts for the "Set in" summary and
 * useGenres with lib/genreChoices.ts for the genres in it (S1-E3-01).
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';

import type { WizardStep } from '@/components/ui/StepWizard';
import { languageMenuName, type LanguageChoice } from '@/lib/language-names';

import type { Genre } from '../api/genres';
import type { StoryCategory } from '../api/stories';
import type { SetStoryAnswer, StoryAnswers, StoryFieldErrors } from './storyAnswers';
import { chosenGenreNames } from '../lib/genreChoices';
import { setInPhrase } from '../lib/setInCountries';
import { useGenres } from './useGenres';

import { CoverSection } from '../components/CoverSection';
import { InWizardFormSections } from '../components/FormSection';
import { NewStoryBasicsStep } from '../components/NewStoryBasicsStep';
import { NewStoryCategoryStep } from '../components/NewStoryCategoryStep';
import { StoryLabelsSection } from '../components/StoryLabelsSection';
import { StoryVisibilitySection } from '../components/StoryVisibilitySection';

/** Which answers each step asks for, in step order; every other answer belongs to the last step. */
export const newStoryStepFields: readonly (readonly (keyof StoryAnswers)[])[] = [
  ['categorySlug', 'languageCode'],
  ['storyId', 'title', 'blurb', 'genreSlugs', 'moodSlugs', 'tags', 'setInCountries'],
  ['cover'],
  ['visibility'],
];

/**
 * The step that holds a field: the step listed for it, else the last step (labels and rating).
 *
 * @param field - an answer with a mistake
 * @returns the step's index, from 0
 */
export function stepOfField(field: keyof StoryAnswers): number {
  const index = newStoryStepFields.findIndex((fields) => fields.includes(field));
  return index === -1 ? newStoryStepFields.length : index;
}

/** What the steps need from the page. */
export interface NewStoryStepsInput {
  answers: StoryAnswers;
  errors: StoryFieldErrors;
  set: SetStoryAnswer;
  languages: readonly LanguageChoice[];
  categories: StoryCategory[];
  penName: string;
}

/** What the summaries are written from. */
interface SummaryInput {
  answers: StoryAnswers;
  genres: readonly Genre[];
  t: TFunction<'writing'>;
  language: string;
}

/** The done summaries, a few words per step. */
function stepSummaries({ answers, genres, t, language }: SummaryInput): string[] {
  const title = answers.title.trim() === '' ? t('newStory.summary.noTitle') : answers.title.trim();
  // Board D02: "Step 1 · Fiction, English"; the language named in the interface language (S1-E3-01).
  const categoryLanguage = [
    answers.categorySlug === '' ? '' : t(`categories.${answers.categorySlug}`),
    languageMenuName(answers.languageCode, language),
  ];
  const basics = [
    title,
    // S1-E3-01: the genres' names, as picked ("Cosy mystery, Family saga"); none for poetry.
    answers.categorySlug === 'poetry'
      ? ''
      : chosenGenreNames(answers.genreSlugs, genres, language).join(', '),
    answers.setInCountries.length > 0 && answers.categorySlug !== 'poetry'
      ? t('newStory.summary.setIn', { countries: setInPhrase(answers.setInCountries, language) })
      : '',
  ];
  const coverKeys = {
    automatic: 'newStory.summary.coverAutomatic',
    drawn: 'newStory.summary.coverDrawn',
    upload: 'newStory.summary.coverUpload',
  } as const;
  return [
    categoryLanguage.filter((part) => part !== '').join(', '),
    basics.filter((part) => part !== '').join(', '),
    t(coverKeys[answers.cover.kind]),
    t(`visibility.options.${answers.visibility}`),
    '',
  ];
}

/**
 * Builds the wizard's steps.
 *
 * @param input - the form's answers, mistakes and setter, the choices and the pen name
 * @returns the five steps, for NewStoryPage
 */
export function useNewStorySteps(input: NewStoryStepsInput): WizardStep[] {
  const { t, i18n } = useTranslation('writing');
  const { answers, errors, set } = input;
  const { genres } = useGenres();
  const summaries = stepSummaries({ answers, genres, t, language: i18n.language });
  const contents = [
    <NewStoryCategoryStep
      key="categoryLanguage"
      answers={answers}
      errors={errors}
      categories={input.categories}
      languages={input.languages}
      set={set}
    />,
    <NewStoryBasicsStep key="basics" answers={answers} errors={errors} set={set} />,
    <InWizardFormSections key="cover" heading={t('newStory.steps.cover')}>
      <CoverSection
        storyId={answers.storyId}
        title={answers.title}
        penName={input.penName}
        cover={answers.cover}
        onChange={(cover) => set('cover', cover)}
        isPreviewBeside
      />
    </InWizardFormSections>,
    <InWizardFormSections key="whoCanRead" heading={t('newStory.steps.whoCanRead')}>
      <StoryVisibilitySection answers={answers} set={set} />
    </InWizardFormSections>,
    <InWizardFormSections key="labels" heading={t('newStory.steps.labels')}>
      <StoryLabelsSection answers={answers} errors={errors} set={set} />
    </InWizardFormSections>,
  ];
  // Board D17: a book of poems calls its second step "The book".
  const basicsTitle = answers.categorySlug === 'poetry' ? 'book' : 'basics';
  const keys = ['categoryLanguage', 'basics', 'cover', 'whoCanRead', 'labels'] as const;
  return keys.map((key, index) => ({
    key,
    title: t(`newStory.steps.${key === 'basics' ? basicsTitle : key}`),
    summary: summaries[index] ?? '',
    // Steps 3 and 4 start with good answers; the board's foot has no Skip, so none is skippable.
    isOptional: false,
    content: contents[index],
  }));
}
