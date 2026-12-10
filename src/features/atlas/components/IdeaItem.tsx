/**
 * IdeaItem: one question, idea, to-do or decision on the Ideas page (story S1-E17-28; redrawn by
 * user stories bundle 6, story 6.12, board E31: "Tick a note to mark it done; it shows “Done on 2
 * Nov” and the outcome the writer added (Action or outcome) … Delete (the bin) takes the note away
 * with “Removed. Undo” for 8 seconds. The type is a word in bold, never colour alone").
 *
 * A row under a hairline, as the kit's .inote draws it (NEWLOOK-8b): the 28 px Done tick-box,
 * then the kind as a bold word with "· about" and the first character or entry the note links to,
 * the note with its [[Name]] links as links (S1-E17-31), and once done "Done on 2 Nov." with the
 * outcome. At the end the "…" More menu: Edit opens the note's text, "Action or outcome" and kind
 * in place, each saving by itself, with Done to close them (the board draws no way to write the
 * outcome, which the story asks for; docs/board-fixes.md), and Delete deletes it at once and
 * offers Undo in the shared note (design books item 14).
 * Who uses it: IdeasPage. What it calls: the save, remove, putBack and onRemoved props
 * (useStoryIdeas), useUndo, RowMoreMenu, CrossLink, CrossLinkText and CrossLinkChips.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { dateLocaleFor, withShortSeptember } from '@/lib/romania-time';
import { useUndo } from '@/lib/undo/useUndo';

import {
  ideaKinds,
  type RemovedStoryIdea,
  type StoryIdea,
  type StoryIdeaChange,
} from '../api/ideas';
import type { BookSeries } from '../api/seriesItems';
import { useCrossLinks } from '../hooks/useCrossLinks';
import { resolveCrossLink, splitCrossLinks } from '../lib/crossLinks';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CrossLink } from './CrossLink';
import { CrossLinkChips } from './CrossLinkChips';
import { CrossLinkText } from './CrossLinkText';
import { PlanSelectField } from './PlanSelectField';
import { PlanTextField } from './PlanTextField';
import { RowMoreMenu } from './RowMoreMenu';
import { SeriesItemLabel } from './SeriesItemLabel';
import { SeriesShareLine } from './SeriesShareLine';

/** What the item needs. */
export interface IdeaItemProps {
  idea: StoryIdea;
  save: (change: StoryIdeaChange) => Promise<void>;
  /** Deletes the note and hands back the removed row; throws when it can't. */
  remove: () => Promise<RemovedStoryIdea>;
  /** Puts the removed row back (Undo); throws when it can't. */
  putBack: (removed: RemovedStoryIdea) => Promise<void>;
  /** Called once the note is deleted, so the focus has somewhere to go. */
  onRemoved: () => void;
  /** The book's series, or null for a book in none (PREMIUM-2b). */
  series?: BookSeries | null;
  /** The book open now, for "Move into the series". */
  storySlug?: string;
}

/**
 * For a book in a series: the label under the note, and while editing, how many books share a
 * series idea or "Move into the series" for the book's own (PREMIUM-2b, board E42).
 */
function IdeaSeriesParts({
  idea,
  series,
  storySlug,
  isEditing,
}: {
  idea: StoryIdea;
  series: BookSeries;
  storySlug: string;
  isEditing: boolean;
}) {
  return (
    <div className="mt-2 flex min-w-0 flex-col items-start gap-2">
      <SeriesItemLabel fromSeries={idea.fromSeries} />
      {isEditing && (
        <SeriesShareLine
          storySlug={storySlug}
          series={series}
          kind="idea"
          itemId={idea.id}
          fromSeries={idea.fromSeries}
          sharedWith={series.bookCount}
        />
      )}
    </div>
  );
}

/**
 * The Done tick-box as the kit's .itick draws it: a 28 px square with the control edge, filled with
 * the selected colour and a white tick once done. The real checkbox is the square itself (drawn
 * with appearance-none), so it keeps its keyboard and screen reader behaviour.
 */
function DoneTick({ idea, save }: Pick<IdeaItemProps, 'idea' | 'save'>) {
  const { t } = useAtlasTranslation();
  // While a tick saves, the box shows the writer's choice instead of the last saved state.
  const [pendingDone, setPendingDone] = useState<boolean | null>(null);
  const [hasFailed, setHasFailed] = useState(false);
  const isDone = pendingDone ?? idea.doneAt !== null;

  /** Saves the tick; the database records the date (S1-E17-28). */
  async function tick(checked: boolean) {
    setHasFailed(false);
    setPendingDone(checked);
    await save({ is_done: checked }).catch(() => setHasFailed(true));
    setPendingDone(null);
  }

  return (
    <div className="flex flex-none flex-col">
      <label className="relative inline-flex size-7 items-center justify-center">
        <input
          type="checkbox"
          className="peer size-7 cursor-pointer appearance-none rounded-cover border border-(--control-border) bg-editor-paper checked:border-(--quiet-pressed-bg) checked:bg-(--quiet-pressed-bg)"
          checked={isDone}
          aria-label={t('ideas.doneNamed', { body: idea.body })}
          onChange={(changed) => void tick(changed.target.checked)}
        />
        <span className="pointer-events-none absolute hidden text-(--quiet-pressed-text) peer-checked:inline-flex">
          <ActionIcon name="check" size={18} />
        </span>
      </label>
      {hasFailed && <Notice tone="error">{t('ideas.tickFailed')}</Notice>}
    </div>
  );
}

/**
 * "Question · about Mara Rus": the kind in bold, then the first character or entry the note links
 * to with [[their name]], as a link to it (board E31).
 */
function IdeaKindLine({ idea }: { idea: StoryIdea }) {
  const { t } = useAtlasTranslation();
  const { slug, index, isLoaded } = useCrossLinks();
  const firstLink = splitCrossLinks(idea.body).find((piece) => piece.kind === 'link');
  return (
    <p className="m-0 type-meta text-ink-muted">
      <b className="font-semibold text-ink-heading">{t(`ideas.kinds.${idea.kind}`)}</b>
      {firstLink !== undefined && firstLink.kind === 'link' && (
        <>
          {' · '}
          {t('ideas.about')}{' '}
          <CrossLink
            slug={slug}
            name={firstLink.name}
            target={isLoaded ? resolveCrossLink(firstLink.name, index) : undefined}
          />
        </>
      )}
    </p>
  );
}

/** The note as it reads: the kind line, the words, and "Done on 2 Nov." with the outcome. */
function IdeaReading({ idea }: { idea: StoryIdea }) {
  const { t, i18n } = useAtlasTranslation();
  const isDone = idea.doneAt !== null;
  // Board E31: "Done on 2 Nov." (the day and the short month, British order in English), then
  // the outcome.
  const doneDate = isDone
    ? withShortSeptember(
        new Intl.DateTimeFormat(dateLocaleFor(i18n.language), {
          day: 'numeric',
          month: 'short',
        }).format(new Date(idea.doneAt ?? '')),
      )
    : null;
  return (
    <>
      <IdeaKindLine idea={idea} />
      {/* A done note keeps the ink colour (board E31); the tick and "Done on …" say it is done. */}
      <p data-testid="atlas-idea-body" className="m-0 type-body break-words text-ink">
        <CrossLinkText text={idea.body} />
      </p>
      {doneDate !== null && (
        <p className="m-0 type-meta break-words whitespace-pre-line text-ink-muted">
          {t('ideas.doneOn', { date: doneDate })}
          {idea.outcome !== '' && ' '}
          {idea.outcome !== '' && <CrossLinkText text={idea.outcome} />}
        </p>
      )}
      {!isDone && idea.outcome !== '' && (
        <p className="m-0 type-meta break-words whitespace-pre-line text-ink-muted">
          <CrossLinkText text={idea.outcome} />
        </p>
      )}
    </>
  );
}

/** The note's fields, each saving by itself: its words, "Action or outcome" and its type. */
function IdeaEditor({
  idea,
  save,
  onDone,
}: Pick<IdeaItemProps, 'idea' | 'save'> & { onDone: () => void }) {
  const { t } = useAtlasTranslation();
  const idBase = `atlas-idea-${idea.id}`;
  return (
    <div className="mt-2 flex min-w-0 flex-col gap-3">
      <PlanTextField
        id={`${idBase}-body`}
        label={t('ideas.body')}
        savedValue={idea.body}
        maxLength={1000}
        isValid={(typed) => typed.trim() !== ''}
        invalidMessage={t('ideas.add.empty')}
        save={async (typed) => save({ body: typed })}
      />
      <PlanTextField
        id={`${idBase}-outcome`}
        label={t('ideas.outcome')}
        hint={t('ideas.outcomeHint')}
        savedValue={idea.outcome}
        isMultiline
        maxLength={2000}
        save={async (typed) => save({ outcome: typed })}
      />
      <PlanSelectField
        id={`${idBase}-kind`}
        label={t('ideas.add.kind')}
        options={ideaKinds.map((option) => ({ value: option, label: t(`ideas.kinds.${option}`) }))}
        savedValue={idea.kind}
        save={async (chosen) => {
          const kind = ideaKinds.find((option) => option === chosen);
          if (kind !== undefined) await save({ kind });
        }}
      />
      <CrossLinkChips texts={[idea.body, idea.outcome]} />
      <Button variant="secondary" className="self-start" onClick={onDone}>
        {t('ideas.closeEditor')}
      </Button>
    </div>
  );
}

/**
 * Deletes the note at once and offers Undo in the shared note, or says plainly that it couldn't.
 *
 * @returns whether the last delete failed, and the delete itself
 */
function useDeleteWithUndo({ remove, putBack, onRemoved }: IdeaItemProps) {
  const { t } = useAtlasTranslation();
  const { offerUndo } = useUndo();
  const [hasFailed, setHasFailed] = useState(false);
  async function deleteNow() {
    setHasFailed(false);
    // Step 1: delete; on a failure the row stays and says so.
    let removed: RemovedStoryIdea;
    try {
      removed = await remove();
    } catch {
      setHasFailed(true);
      return;
    }
    // Step 2: the row is gone, so the focus moves on, and the note offers Undo for 8 seconds.
    onRemoved();
    offerUndo({ message: t('ideas.removed'), undo: async () => putBack(removed) });
  }
  return { hasFailed, deleteNow };
}

/**
 * Renders one note as a row of the list.
 *
 * @returns the list item, with its fields while it is being edited
 */
export function IdeaItem(props: IdeaItemProps) {
  const { t } = useAtlasTranslation();
  const { idea, save } = props;
  const [isEditing, setIsEditing] = useState(false);
  const { hasFailed, deleteNow } = useDeleteWithUndo(props);
  return (
    <li
      id={`atlas-idea-${idea.id}`}
      data-testid="atlas-idea-item"
      className="flex items-start gap-3 border-b border-hairline py-3"
    >
      <DoneTick idea={idea} save={save} />
      <div className="flex min-w-0 flex-1 flex-col">
        <IdeaReading idea={idea} />
        {props.series !== undefined && props.series !== null && (
          <IdeaSeriesParts
            idea={idea}
            series={props.series}
            storySlug={props.storySlug ?? ''}
            isEditing={isEditing}
          />
        )}
        {isEditing && <IdeaEditor idea={idea} save={save} onDone={() => setIsEditing(false)} />}
        <div aria-live="polite">
          {hasFailed && <Notice tone="error">{t('ideas.deleteFailed')}</Notice>}
        </div>
      </div>
      {/* Board E31: the "…" More menu holds Edit and Delete. */}
      <RowMoreMenu
        isCompact
        label={t('ideas.moreNamed', { body: idea.body })}
        items={[
          { key: 'edit', label: t('ideas.edit'), onSelect: () => setIsEditing(true) },
          { key: 'delete', label: t('ideas.delete'), onSelect: () => void deleteNow() },
        ]}
      />
    </li>
  );
}
