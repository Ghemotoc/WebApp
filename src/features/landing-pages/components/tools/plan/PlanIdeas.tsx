/**
 * PlanIdeas: the Ideas part of the sample plan (S1-E11-97): notes with their kind, what each is
 * about and the planner's tick. IdeaItem saves every change, so this draws the same row without
 * the saving; the tick is a picture, and a done note says so to a screen reader.
 * Who shows it: TryAtlasPanel. What it calls: parsePlanIdeas and the planner's texts.
 */
import { ActionIcon } from '@/components/icons/ActionIcon';
import { useAtlasTranslation } from '@/features/atlas/registerAtlasTranslations';

import { parsePlanIdeas, type PlanIdea } from '../../../lib/planSample';

/** The tick as the Ideas page draws it: an open square, or a filled one with a check. */
function TickPicture({ isDone }: { isDone: boolean }) {
  if (!isDone) {
    return (
      <span
        aria-hidden="true"
        className="size-7 shrink-0 rounded-cover border border-(--control-border) bg-editor-paper"
      />
    );
  }
  return (
    <span
      aria-hidden="true"
      className="inline-flex size-7 shrink-0 items-center justify-center rounded-cover bg-(--quiet-pressed-bg) text-(--quiet-pressed-text)"
    >
      <ActionIcon name="check" size={18} />
    </span>
  );
}

/** One note: its tick, its kind with what it is about, and its words. */
function IdeaRow({ idea }: { idea: PlanIdea }) {
  const { t } = useAtlasTranslation();
  return (
    <li className="flex items-start gap-3 py-4">
      <TickPicture isDone={idea.isDone} />
      <div className="flex min-w-0 flex-col gap-1">
        <p className="m-0 type-meta text-ink-muted">
          <b className="font-semibold text-ink-heading">{t(`ideas.kinds.${idea.kind}`)}</b>
          {` · ${t('ideas.about')} ${idea.about}`}
          {idea.isDone && <span className="sr-only">{` · ${t('ideas.doneHeading')}`}</span>}
        </p>
        <p className="m-0 type-body wrap-anywhere text-ink">{idea.words}</p>
      </div>
    </li>
  );
}

/**
 * Renders the part.
 *
 * @param props.ideas - the block's note lines
 * @returns the notes, a fine line between them
 */
export function PlanIdeas({ ideas }: { ideas: string }) {
  return (
    <ul className="m-0 list-none divide-y divide-hairline p-0">
      {parsePlanIdeas(ideas).map((idea) => (
        <IdeaRow key={idea.words} idea={idea} />
      ))}
    </ul>
  );
}
