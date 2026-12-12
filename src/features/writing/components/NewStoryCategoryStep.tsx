/**
 * NewStoryCategoryStep: step 1 of a new story, "Category and language" (board D16, NEWLOOK-7a;
 * Robert, 27 and 29 Nov 2026).
 *
 * "What are you writing?" with the four category cards (CategoryPickCards, nothing picked at
 * first), then "Language of the story" right under them: it starts as the language of the site
 * the writer uses, never Romanian by default (bug 8, PR #724), and the line under it says other
 * languages come later as editions of the same story.
 * Who shows it: useNewStorySteps, as the wizard's first step. What it calls: CategoryPickCards
 * and LanguagePicker.
 */
import { useTranslation } from 'react-i18next';

import type { LanguageChoice } from '@/lib/language-names';

import type { StoryCategory } from '../api/stories';
import type { SetStoryAnswer, StoryAnswers, StoryFieldErrors } from '../hooks/storyAnswers';

import { CategoryPickCards } from './CategoryPickCards';
import { LanguagePicker } from './LanguagePicker';

/** What the step needs. */
export interface NewStoryCategoryStepProps {
  answers: StoryAnswers;
  errors: StoryFieldErrors;
  categories: StoryCategory[];
  /** Every language a story may be written in, named in the interface language. */
  languages: readonly LanguageChoice[];
  set: SetStoryAnswer;
}

/**
 * Renders the step.
 *
 * @returns the category question and the language field
 */
export function NewStoryCategoryStep({
  answers,
  errors,
  categories,
  languages,
  set,
}: NewStoryCategoryStepProps) {
  const { t } = useTranslation('writing');
  const languageProblem = errors.languageCode === undefined ? undefined : t(errors.languageCode);
  return (
    <div className="flex flex-col gap-8">
      <section className="flex flex-col gap-3">
        <h2 id="story-category-question" className="m-0 type-heading text-ink-heading">
          {t('newStory.whatAreYouWriting')}
        </h2>
        <CategoryPickCards
          headingId="story-category-question"
          categories={categories}
          value={answers.categorySlug}
          onChange={(slug) => set('categorySlug', slug)}
          errorMessage={errors.categorySlug === undefined ? undefined : t('errors.pickCategory')}
        />
      </section>
      <section className="flex max-w-[560px] flex-col gap-2">
        <LanguagePicker
          id="story-language"
          label={t('newStory.language')}
          choices={languages}
          value={answers.languageCode}
          onChange={(value) => set('languageCode', value)}
          descriptionId="story-language-hint"
        />
        {/* The hint, or the mistake in its place, read with the picker (aria-describedby). */}
        <p
          id="story-language-hint"
          className={
            languageProblem === undefined ? 'm-0 type-meta' : 'm-0 type-meta text-destructive'
          }
        >
          {languageProblem ?? t('newStory.languageStartsHint')}
        </p>
      </section>
    </div>
  );
}
