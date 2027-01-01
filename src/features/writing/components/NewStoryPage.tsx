/**
 * NewStoryPage: "Start a new story", screen 4.2 (story S1-E3-01; NEWLOOK-7a, boards D16, D02 and
 * D17).
 *
 * Who shows it: the router, at /write/new; the "New story" button on /write leads here.
 * What it shows: the breadcrumb, the heading and the lead line, then the five steps as one row
 * (NewStoryStepBar), the open step's fields alone under it, and the form foot (Next, Back, Cancel
 * and "Nothing is public until the first chapter is published."). Step 1 is the category and the
 * language, step 2 the basics (the book, for poetry), then the cover, who can read it and the
 * labels, rating and AI. "Next" (or Enter) checks the open step's own answers first; on step 5 the
 * main button creates the story, and when a mistake is found it names the steps to finish and
 * opens the first of them. The preview sits beside the steps from 1200 px and after them below
 * that (NewStoryPreview).
 * Without an idea, NoIdeaYet leads to the writing prompts (S1-E21-01).
 * Coming from the hub's "Write from this prompt" (?prompt=<ID>, GAPS-12c), PromptNote shows the
 * prompt under the header and the new story remembers it. Coming from a writing guide's "Start a
 * draft" (?guide=<address>, GUIDES-2), GuideExerciseNote shows the guide's exercise there. Coming
 * from the Write card of the home page's sketch (?from=sketch, KEEPIT-1), a note says the sketch
 * becomes chapter 1.
 * Each new step starts at the step row, and a refused press goes to the first field with a mistake
 * (useWizardArrival, S1-E3-19).
 * What it calls: useNewStoryForm (the answers, checks and create_story()), useStoryFormOptions
 * (languages and categories), useMyNames (the pen name for the preview), useNewStorySteps and
 * useStepWizard (the steps).
 * A visitor who isn't logged in goes straight to the log-in page, which comes back here
 * (SignInRedirect; Robert, 12 Dec 2026).
 * Errors: a read-only account or a failed save shows a plain message above the buttons.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useSearchParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useStepWizard } from '@/components/ui/useStepWizard';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { displayName } from '@/features/account/lib/nameRules';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';
import { GuideExerciseNote } from '@/features/guides/components/GuideExerciseNote';
import { PromptNote } from '@/features/hub/components/PromptNote';
import { WritingLanguageContext } from '@/lib/writing-language';

import { useNewStoryForm } from '../hooks/useNewStoryForm';
import { newStoryStepFields, stepOfField, useNewStorySteps } from '../hooks/useNewStorySteps';
import { useStoryFormOptions } from '../hooks/useStoryFormOptions';
import { useWizardArrival } from '../hooks/useWizardArrival';

import { NewStoryFormFoot } from './NewStoryFormFoot';
import { NewStoryPreview } from './NewStoryPreview';
import { NewStoryStepBar } from './NewStoryStepBar';
import { NoIdeaYet } from './NoIdeaYet';
import { WritingBreadcrumb } from './WritingBreadcrumb';

/**
 * The page top (board D16): the breadcrumb "Writing / New story", the heading, the lead line and
 * the writing prompt or guide exercise, if any.
 */
function NewStoryHeader() {
  const { t } = useTranslation('writing');
  const [searchParams] = useSearchParams();
  const fromSketch = searchParams.get('from') === 'sketch';
  return (
    <header className="flex flex-col gap-3">
      <WritingBreadcrumb
        crumbs={[{ label: t('breadcrumb.writing'), to: '/write' }, { label: t('newStory.crumb') }]}
      />
      <h1 className="m-0 type-display text-ink-heading">{t('newStory.heading')}</h1>
      <p className="m-0 type-lead text-ink">{t('newStory.intro')}</p>
      {/* The way to the prompts, for a writer who starts without an idea (S1-E21-01). */}
      <NoIdeaYet />
      {/* The writing prompt, when the writer came from the hub's "Write from this prompt". */}
      <PromptNote />
      {/* A guide's exercise, when the writer came from its "Start a draft" (GUIDES-2). */}
      <GuideExerciseNote />
      {/* The home page's sketch, when the writer came from its card in Write (KEEPIT-1). */}
      {fromSketch && <Notice tone="info">{t('keptSketch.newStoryNote')}</Notice>}
    </header>
  );
}

/**
 * The wizard's moves: "Next" checks the open step's own answers first; Create checks them all
 * and, on a mistake, opens the first step that holds one and names every such step. Moving to
 * another step clears the list of missing steps and scrolls back to the step row (arrival).
 *
 * @returns the form, the wizard's place, the arrival refs, the moves, the steps and the steps still missing
 */
function useNewStoryWizard(penName: string) {
  const form = useNewStoryForm();
  const options = useStoryFormOptions();
  const steps = useNewStorySteps({ ...form, ...options, penName });
  const wizard = useStepWizard(steps.length);
  const arrival = useWizardArrival(wizard.openIndex);
  const [missingSteps, setMissingSteps] = useState<string[]>([]);
  const isLastStep = wizard.openIndex === steps.length - 1;

  function next() {
    // Step 1 needs a category (FORMS-1) and step 2 a title and a blurb; the others start right.
    const fields = newStoryStepFields[wizard.openIndex] ?? [];
    if (form.checkFields(fields)) wizard.goToNextStep();
    else arrival.showFirstMistake();
  }

  function back() {
    setMissingSteps([]);
    wizard.goToPreviousStep();
  }

  function create(opensImport: boolean) {
    const fieldsWithMistakes = form.submit(opensImport);
    // Step 1: the steps that hold a mistake, in order, named above the button.
    const stepIndexes = [...new Set(fieldsWithMistakes.map(stepOfField))].sort((a, b) => a - b);
    setMissingSteps(stepIndexes.map((index) => steps[index]?.title ?? ''));
    if (stepIndexes.length === 0) return;
    // Step 2: the first of them opens, unless it is already open.
    const firstStep = stepIndexes[0] ?? 0;
    if (firstStep !== wizard.openIndex) wizard.openStep(firstStep);
    arrival.showFirstMistake();
  }

  return { form, options, steps, wizard, arrival, isLastStep, missingSteps, next, back, create };
}

/**
 * Renders the page.
 *
 * @returns the new story screen
 */
export function NewStoryPage() {
  const { t } = useTranslation('writing');
  const { names, isKnown, isSignedIn } = useMyNames();
  const penName = names === null ? '' : (displayName(names.handle, names.penName) ?? '');
  const { form, options, steps, wizard, arrival, isLastStep, missingSteps, next, back, create } =
    useNewStoryWizard(penName);
  const { stepsRef, formRef } = arrival;

  // A visitor goes straight to log in and comes back here afterwards (Robert, 12 Dec 2026).
  if (isKnown && !isSignedIn) return <SignInRedirect />;

  return (
    <PageContainer className="tmc-rise pt-10 pb-6">
      <title>{t('newStory.documentTitle')}</title>
      {/* Board D16 (.hm): the steps and a 400 px preview column from 1200 px, one column below. */}
      <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <div className="flex min-w-0 flex-col gap-10">
          <NewStoryHeader />
          {options.loadFailed && <Notice tone="error">{t('errors.loadFailed')}</Notice>}
          <div ref={stepsRef}>
            <NewStoryStepBar steps={steps} openIndex={wizard.openIndex} />
          </div>
          <form
            ref={formRef}
            tabIndex={-1}
            noValidate
            aria-label={steps[wizard.openIndex]?.title}
            className="flex min-w-0 flex-col gap-10 focus:outline-none"
            onSubmit={(event) => {
              // Next and Enter move on a step; on the last step they create the story.
              event.preventDefault();
              if (isLastStep) create(false);
              else next();
            }}
          >
            {/* The boxes carry the story's language as soon as it is chosen (S1-E3-29). */}
            <WritingLanguageContext value={form.answers.languageCode}>
              <div key={steps[wizard.openIndex]?.key}>{steps[wizard.openIndex]?.content}</div>
            </WritingLanguageContext>
            <NewStoryFormFoot
              isFirstStep={wizard.openIndex === 0}
              isLastStep={isLastStep}
              isPoetry={form.answers.categorySlug === 'poetry'}
              isSubmitting={form.isSubmitting}
              formError={form.formError}
              missingSteps={missingSteps}
              onBack={back}
              onCreateAndImport={() => create(true)}
            />
          </form>
        </div>
        <NewStoryPreview answers={form.answers} penName={penName} openIndex={wizard.openIndex} />
      </div>
    </PageContainer>
  );
}
