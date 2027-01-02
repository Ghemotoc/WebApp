/**
 * ImportManuscriptPage: "Import a manuscript" into a story the writer already has (story S1-E3-31;
 * approved by Robert on 31 December 2026; boards D24 to D27).
 *
 * Three steps on one page: choose a file, review the chapters that were found, save them as drafts
 * after the story's last chapter. Nothing is published, and the file never leaves the computer: only
 * the reviewed chapters are sent.
 * Who shows it: the router, at /write/s/:storySlug/import; "Import" on the Chapters page and "Create
 * and import a file" on the new story form lead here.
 * What it calls: useMyStories (the story), useManuscriptImport (the steps) and useFileDrop.
 * A visitor goes to the log-in page and comes back here (SignInRedirect).
 */
import { useEffect, useRef, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';
import type { MyStory } from '@/features/writing/api/stories';
import { NewStoryStepBar } from '@/features/writing/components/NewStoryStepBar';
import { WritingBreadcrumb } from '@/features/writing/components/WritingBreadcrumb';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { WritingLanguageContext } from '@/lib/writing-language';

import { useFileDrop } from '../hooks/useFileDrop';
import {
  importSteps,
  useManuscriptImport,
  type ManuscriptImport,
} from '../hooks/useManuscriptImport';
import { useImportTranslation } from '../registerManuscriptImportTranslations';

import { ChooseFileStep } from './ChooseFileStep';
import { ImportSide } from './ImportSide';
import { ReviewStep } from './ReviewStep';
import { SaveStep } from './SaveStep';

/** The breadcrumb, the heading and the line under it. */
function ImportHeader({ story }: { story: MyStory }) {
  const { t } = useImportTranslation();
  const { t: tWriting } = useTranslation('writing');
  return (
    <header className="flex flex-col gap-3">
      <WritingBreadcrumb
        crumbs={[
          { label: tWriting('breadcrumb.writing'), to: '/write' },
          { label: story.title, to: `/write/s/${story.slug}/chapters` },
          { label: t('chapters.importButton') },
        ]}
      />
      <h1 className="m-0 type-display text-ink-heading">{t('import.title')}</h1>
      <p className="m-0 type-lead text-ink">{t('import.intro')}</p>
    </header>
  );
}

/** The steps' names, and what each holds once it is done. */
function useStepWords({ manuscript, review }: ManuscriptImport) {
  const { t } = useImportTranslation();
  return [
    { key: 'choose', title: t('import.steps.choose'), summary: manuscript?.fileName ?? '' },
    {
      key: 'review',
      title: t('import.steps.review'),
      summary: t('counted.chapters', { count: review.kept.length }),
    },
    { key: 'save', title: t('import.steps.save'), summary: '' },
  ];
}

/** The open step under its heading; a new step takes the focus at its top. */
function StepSection({
  title,
  step,
  children,
}: {
  title: string;
  step: number;
  children: ReactNode;
}) {
  const headingRef = useRef<HTMLHeadingElement>(null);
  const shownStep = useRef(step);
  useEffect(() => {
    // Not on the first render, where the page starts itself.
    if (shownStep.current === step) return;
    shownStep.current = step;
    window.scrollTo({ top: 0 });
    headingRef.current?.focus({ preventScroll: true });
  }, [step]);
  return (
    <section aria-labelledby="import-step-heading" className="flex min-w-0 flex-col gap-4">
      <h2
        ref={headingRef}
        id="import-step-heading"
        tabIndex={-1}
        className="m-0 type-heading text-ink-heading focus:outline-none"
      >
        {title}
      </h2>
      {children}
    </section>
  );
}

/** What the open step shows. */
function OpenStep({
  flow,
  isOver,
  backTo,
}: {
  flow: ManuscriptImport;
  isOver: boolean;
  backTo: string;
}) {
  const { step, manuscript, review } = flow;
  if (step === importSteps.choose || manuscript === null) {
    return <ChooseFileStep file={flow.file} isOver={isOver} backTo={backTo} />;
  }
  if (step === importSteps.review) {
    return (
      <ReviewStep
        manuscript={manuscript}
        review={review}
        backTo={backTo}
        onSave={flow.save}
        onChooseAnother={flow.chooseAnother}
        onSwitchLines={flow.switchLines}
        hasLostCuts={flow.hasLostCuts}
      />
    );
  }
  return (
    <SaveStep
      saving={flow.saving}
      chapters={review.kept}
      backTo={backTo}
      onSaveRest={flow.saveRest}
      onSaveWithout={flow.saveWithout}
    />
  );
}

/** The page once the story is known. */
function ImportBody({ story }: { story: MyStory }) {
  const { t } = useImportTranslation();
  const flow = useManuscriptImport(story);
  const steps = useStepWords(flow);
  const isChoosing = flow.step === importSteps.choose;
  // A second file dropped while the first is read takes its place.
  const isOver = useFileDrop(isChoosing ? flow.file.read : null);
  return (
    <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      <div className="flex min-w-0 flex-col gap-10">
        <ImportHeader story={story} />
        <NewStoryStepBar
          steps={steps}
          openIndex={flow.step}
          label={t('import.reader.steps')}
          columnsClassName="grid-cols-3"
        />
        <WritingLanguageContext value={story.languageCode}>
          <StepSection title={steps[flow.step]?.title ?? ''} step={flow.step}>
            <OpenStep flow={flow} isOver={isOver} backTo={`/write/s/${story.slug}/chapters`} />
          </StepSection>
        </WritingLanguageContext>
      </div>
      <ImportSide story={story} kept={isChoosing ? null : flow.review.kept} />
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the import, a wait, or a plain message
 */
export function ImportManuscriptPage() {
  const { t } = useImportTranslation();
  const { t: tWriting } = useTranslation('writing');
  const { storySlug = '' } = useParams();
  const writing = useMyStories();
  const story = writing.stories.find((candidate) => candidate.slug === storySlug);
  if (writing.isKnown && !writing.isSignedIn) return <SignInRedirect />;
  return (
    <PageContainer className="tmc-rise pt-8 pb-12">
      <title>{t('import.title')}</title>
      {writing.isKnown && story === undefined && (
        <Notice tone="error">{tWriting('settings.notFound')}</Notice>
      )}
      {story !== undefined && <ImportBody key={story.slug} story={story} />}
    </PageContainer>
  );
}
