/**
 * KeptSketchCard: the draft a member typed in the home page's small editor before joining, shown
 * at the top of Write (KEEPIT-1; Robert, 12 Dec 2026, card 06:05 UTC: "Kept, finished as
 * chapter 1").
 *
 * Board: D01-Write and D04-WriteEmpty, day and night (canvas V65, kit
 * 05_design/board-refresh/2026-12-12_keepit-home-draft-v65/). A box with "Draft from the home
 * page", the chapter title (or "Untitled chapter") in Literata, a meta line (layout · words ·
 * saved when you joined), the first paragraph as a quote on a white inner box, a line saying it
 * becomes chapter 1 of a new story once the story has its category, rating and language, then
 * "Make it chapter 1" (the New story form, ?from=sketch) and Delete. Delete swaps the buttons for
 * an inline confirm with a danger edge: "Delete the draft for good? It can't come back."
 * Who uses it: YourWritingPage and WriteEmptyState. What it calls: useKeptSketch.
 * Shows nothing when there is no sketch, so most members never see it.
 */
import { useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';

import type { KeptSketchSummary } from '../api/keptSketch';
import { useKeptSketch } from '../hooks/useKeptSketch';
import { readableOpening } from '../lib/readableOpening';

/** The address of the New story form that turns the sketch into chapter 1. */
export const newStoryFromSketchPath = '/write/new?from=sketch';

/** The inline confirm Delete opens: a question, Delete for good and Keep it (board V65). */
function DeleteConfirm({
  isBusy,
  onDelete,
  onKeep,
}: {
  isBusy: boolean;
  onDelete: () => void;
  onKeep: () => void;
}) {
  const { t } = useTranslation('writing');
  const groupRef = useRef<HTMLDivElement>(null);
  // The Delete button that opened it is gone, so the focus moves to the question (WCAG 2.4.3).
  useEffect(() => groupRef.current?.focus(), []);
  return (
    <div
      ref={groupRef}
      tabIndex={-1}
      role="group"
      aria-label={t('keptSketch.confirmQuestion')}
      className="flex flex-col gap-3 rounded-field border-2 border-destructive bg-surface-inner p-4"
    >
      <p className="m-0 type-body text-ink">
        <b>{t('keptSketch.confirmQuestion')}</b> {t('keptSketch.confirmLine')}
      </p>
      <ButtonRow>
        <button
          type="button"
          disabled={isBusy}
          onClick={onDelete}
          className={buttonClassName({ variant: 'destructive' })}
        >
          {t('keptSketch.deleteForGood')}
        </button>
        <button type="button" onClick={onKeep} className={buttonClassName({ variant: 'text' })}>
          {t('keptSketch.keep')}
        </button>
      </ButtonRow>
    </div>
  );
}

/** Make it chapter 1 and Delete, with Delete asking once more first. */
function SketchActions({ isBusy, onDelete }: { isBusy: boolean; onDelete: () => void }) {
  const { t } = useTranslation('writing');
  const [isConfirming, setIsConfirming] = useState(false);
  const [wasKept, setWasKept] = useState(false);
  const deleteRef = useRef<HTMLButtonElement>(null);
  // After Keep it, the focus goes back to Delete instead of the top of the page.
  useEffect(() => {
    if (wasKept && !isConfirming) deleteRef.current?.focus();
  }, [wasKept, isConfirming]);
  if (isConfirming) {
    const keep = () => {
      setWasKept(true);
      setIsConfirming(false);
    };
    return <DeleteConfirm isBusy={isBusy} onDelete={onDelete} onKeep={keep} />;
  }
  return (
    <ButtonRow>
      <Link to={newStoryFromSketchPath} className={buttonClassName({ variant: 'secondary' })}>
        {t('keptSketch.makeChapter')}
      </Link>
      <button
        ref={deleteRef}
        type="button"
        onClick={() => setIsConfirming(true)}
        className={buttonClassName({ variant: 'text' })}
      >
        {t('keptSketch.delete')}
      </button>
    </ButtonRow>
  );
}

/** The sketch's title, its facts and its first paragraph as a quote. */
function SketchFacts({ sketch }: { sketch: KeptSketchSummary }) {
  const { t } = useTranslation('writing');
  return (
    <div className="flex min-w-0 flex-col gap-2">
      <p className="m-0 font-story type-subheading font-semibold break-words text-ink-heading">
        {sketch.title === '' ? t('keptSketch.untitled') : sketch.title}
      </p>
      <MetaLine
        facts={[
          { text: t(`keptSketch.layouts.${sketch.layout}`) },
          { text: t('keptSketch.words', { count: sketch.words }) },
          { text: t('keptSketch.savedWhenJoined') },
        ]}
      />
      {sketch.opening !== '' && (
        // The writing itself, not only a count (canvas V65): Literata 17/28 on the inner box.
        // A poem's lines keep their breaks (whitespace-pre-line).
        <blockquote className="m-0 rounded-field border border-border bg-surface-inner px-4 py-3 font-story type-long break-words whitespace-pre-line text-story-ink">
          {readableOpening(sketch.opening)}
        </blockquote>
      )}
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
