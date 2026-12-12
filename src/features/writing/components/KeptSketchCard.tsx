/**
 * KeptSketchCard: the draft a member typed in the home page's small editor before joining, shown
 * at the top of Write (KEEPIT-1; Robert, 12 Dec 2026, card 06:05 UTC: "Kept, finished as
 * chapter 1").
 *
 * A box with "Draft from the home page", the chapter title (or "Untitled chapter"), the layout and
 * the word count, a line saying it becomes chapter 1 of a new story once the story has its
 * category, rating and language, then "Make it chapter 1" (the New story form, ?from=sketch) and
 * Delete, which asks once more before the draft goes for good.
 * No board draws it yet (asked of DESIGN under the builder-gap rule; docs/board-fixes.md): it uses
 * the box surface, the type styles and the buttons of the page around it.
 * Who uses it: YourWritingPage and WriteEmptyState. What it calls: useKeptSketch.
 * Shows nothing when there is no sketch, so most members never see it.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';

import type { KeptSketchSummary } from '../api/keptSketch';
import { useKeptSketch } from '../hooks/useKeptSketch';

/** The address of the New story form that turns the sketch into chapter 1. */
export const newStoryFromSketchPath = '/write/new?from=sketch';

/** Make it chapter 1 and Delete, with Delete asking once more first. */
function SketchActions({ isBusy, onDelete }: { isBusy: boolean; onDelete: () => void }) {
  const { t } = useTranslation('writing');
  const [isConfirming, setIsConfirming] = useState(false);
  if (isConfirming) {
    return (
      <ButtonRow>
        <button
          type="button"
          disabled={isBusy}
          onClick={onDelete}
          className={buttonClassName({ variant: 'destructive' })}
        >
          {t('keptSketch.deleteForGood')}
        </button>
        <button
          type="button"
          onClick={() => setIsConfirming(false)}
          className={buttonClassName({ variant: 'text' })}
        >
          {t('keptSketch.keep')}
        </button>
      </ButtonRow>
    );
  }
  return (
    <ButtonRow>
      <Link to={newStoryFromSketchPath} className={buttonClassName({ variant: 'secondary' })}>
        {t('keptSketch.makeChapter')}
      </Link>
      <button
        type="button"
        onClick={() => setIsConfirming(true)}
        className={buttonClassName({ variant: 'text' })}
      >
        {t('keptSketch.delete')}
      </button>
    </ButtonRow>
  );
}

/** The sketch's title, layout and words. */
function SketchFacts({ sketch }: { sketch: KeptSketchSummary }) {
  const { t } = useTranslation('writing');
  return (
    <div className="flex min-w-0 flex-col gap-1">
      <p className="m-0 font-story type-subheading break-words text-ink-heading">
        {sketch.title === '' ? t('keptSketch.untitled') : sketch.title}
      </p>
      <MetaLine
        facts={[
          { text: t(`keptSketch.layouts.${sketch.layout}`) },
          { text: t('keptSketch.words', { count: sketch.words }) },
        ]}
      />
    </div>
  );
}

/**
 * Renders the card, or nothing when there is no kept sketch.
 *
 * @returns the card
 */
export function KeptSketchCard() {
  const { t } = useTranslation('writing');
  const { sketch, discard } = useKeptSketch();
  if (sketch === null) return null;
  return (
    <section
      aria-labelledby="kept-sketch-heading"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface px-6 py-6"
    >
      <h2 id="kept-sketch-heading" className="m-0 type-heading text-ink-heading">
        {t('keptSketch.heading')}
      </h2>
      <SketchFacts sketch={sketch} />
      <p className="m-0 type-body text-ink">{t('keptSketch.line')}</p>
      {discard.isError && <Notice tone="error">{t('keptSketch.deleteFailed')}</Notice>}
      <SketchActions isBusy={discard.isPending} onDelete={() => discard.mutate()} />
    </section>
  );
}
