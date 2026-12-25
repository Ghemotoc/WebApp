/**
 * NewStoryPreview: the side column of a new story (NEWLOOK-7a, boards D16, D02 and D17).
 *
 * One box with the kicker "Preview": the 112 px cover beside the title in Literata, the pen
 * name, the facts line (newStoryPreviewFacts) and the blurb in small type, in italics while it is
 * empty ("The blurb shows here."; on step 1 "The cover and the card fill in as the steps go.").
 * Under it, what the open step needs said: on step 1 a second box, "What each pick changes"; on
 * step 2 of a story (not a book of poems) the line about the cover we picked.
 * Who shows it: NewStoryPage, beside the steps from 1200 px and after them below that, except on
 * step 3, where the form has the cover's own preview below 1200 px (S1-E3-23). What it
 * calls: DrawnCover with the automatic cover (S1-E3-13), useGenres and MetaLine.
 */
import { useTranslation } from 'react-i18next';

import { automaticCoverFor } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { MetaLine } from '@/components/ui/MetaLine';
import { cn } from '@/lib/utils';

import type { StoryAnswers } from '../hooks/storyAnswers';
import { useGenres } from '../hooks/useGenres';
import { newStoryPreviewFacts } from '../lib/newStoryPreviewFacts';

/** Step 3, the cover, counted from 0. */
const coverStepIndex = 2;

/** What the preview needs. */
export interface NewStoryPreviewProps {
  answers: StoryAnswers;
  penName: string;
  /** The open step, from 0: it picks the note under the box. */
  openIndex: number;
}

/** The blurb, or its italic placeholder while there is none. */
function PreviewBlurb({ blurb, isFirstStep }: { blurb: string; isFirstStep: boolean }) {
  const { t } = useTranslation('writing');
  const isEmpty = blurb.trim() === '';
  const placeholder = isFirstStep ? t('newStory.preview.fillsIn') : t('newStory.preview.noBlurb');
  return (
    <p
      className={cn(
        'm-0 mt-2 type-meta break-words',
        isEmpty ? 'text-ink-muted italic' : 'text-ink',
      )}
    >
      {isEmpty ? placeholder : blurb}
    </p>
  );
}

/** Board D16: why the category matters, in its own box on step 1. */
function WhatEachPickChanges() {
  const { t } = useTranslation('writing');
  return (
    <section
      aria-labelledby="new-story-changes-heading"
      className="flex flex-col gap-3 rounded-card border border-border bg-page p-6"
    >
      <h2 id="new-story-changes-heading" className="m-0 type-subheading text-ink-heading">
        {t('newStory.preview.changesTitle')}
      </h2>
      <p className="m-0 type-body">{t('newStory.preview.changesText')}</p>
    </section>
  );
}

/**
 * Renders the side column.
 *
 * @returns the preview box and the open step's note
 */
export function NewStoryPreview({ answers, penName, openIndex }: NewStoryPreviewProps) {
  const { t, i18n } = useTranslation('writing');
  const { genres } = useGenres();
  const shownTitle = answers.title.trim() === '' ? t('newStory.preview.untitled') : answers.title;
  const hasCoverNote = openIndex === 1 && answers.categorySlug !== 'poetry';
  return (
    <aside
      aria-label={t('newStory.preview.kicker')}
      className={cn('flex flex-col gap-6', openIndex === coverStepIndex && 'max-[1199px]:hidden')}
    >
      <section className="flex flex-col gap-3 rounded-card border border-border bg-page p-6">
        <p className="m-0 type-kicker">{t('newStory.preview.kicker')}</p>
        <div className="grid grid-cols-[112px_minmax(0,1fr)] items-start gap-4">
          {/* A skipped cover shows the automatic design the story gets from its ID (S1-E3-13). */}
          <DrawnCover
            title={shownTitle}
            penName={penName}
            choice={
              answers.cover.kind === 'drawn' ? answers.cover : automaticCoverFor(answers.storyId)
            }
            size="tile"
            className="w-28"
          />
          <div className="flex min-w-0 flex-col">
            <p className="m-0 mb-1 type-subheading break-words text-ink-heading">{shownTitle}</p>
            <p className="m-0 type-meta">{penName}</p>
            <MetaLine facts={newStoryPreviewFacts(answers, genres, t, i18n.language)} />
            <PreviewBlurb blurb={answers.blurb} isFirstStep={openIndex === 0} />
          </div>
        </div>
        {hasCoverNote && <p className="m-0 type-meta">{t('newStory.preview.coverNote')}</p>}
      </section>
      {openIndex === 0 && <WhatEachPickChanges />}
    </aside>
  );
}
