/**
 * TimelineView: the story's in-world timeline (story S1-E17-20; redrawn by user stories bundle 6,
 * story 6.10, board E29).
 *
 * On the paper, one list of events and dated chapters, earliest first by sort value, each row
 * saying "Event" or "Chapter" in words (TimelineView; its hint sits beside the view switch, as
 * board E29 draws it). Beside the paper, in the Atlas's right-hand column, "Add an event" and the
 * sky "Chapters without a date" box (TimelineSide, AtlasFrame's aside: from 1440 px a column of
 * its own, under the paper below that).
 * Who uses it: StorylinePage. What it calls: lib/timeline.ts, usePlanVisibility (the chapter an
 * event waits for), TimelineEventItem, TimelineChapterItem, AddEventForm and UndatedChapters.
 */
import type {
  NewStoryEvent,
  RemovedStoryEvent,
  StoryEvent,
  Storyline,
  StorylineChapter,
  StoryEventChange,
} from '../api/storyline';
import { usePlanVisibility } from '../hooks/usePlanVisibility';
import { timelineItems, undatedChapters } from '../lib/timeline';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AddEventForm } from './AddEventForm';
import { TimelineChapterItem } from './TimelineChapterItem';
import { TimelineEventItem } from './TimelineEventItem';
import { UndatedChapters } from './UndatedChapters';

/** What the timeline needs. */
export interface TimelineViewProps {
  slug: string;
  storyline: Storyline;
  labelOf: (code: string) => string;
  saveEvent: (eventId: string, change: StoryEventChange) => Promise<void>;
  /** Deletes an event and hands back the removed row. */
  removeEvent: (eventId: string) => Promise<RemovedStoryEvent>;
  /** Undo: puts that row back as it was. */
  putBackEvent: (removed: RemovedStoryEvent) => Promise<void>;
}

/** The list's id, so the focus can land on it once an event is deleted. */
const listId = 'atlas-timeline-list';

/** Who tells a chapter, as on the board's cards: the Narrator, a character, or nobody yet. */
function useTellerOf(storyline: Storyline) {
  const { t } = useAtlasTranslation();
  return (chapter: StorylineChapter) => {
    if (chapter.povIsNarrator) return t('chapterPlan.narrator');
    const character = storyline.characters.find(
      (candidate) => candidate.id === chapter.povCharacterId,
    );
    return character?.name ?? null;
  };
}

/**
 * The chapter number each event waits for ("Readers see it from"), from the plan's switches.
 *
 * @returns a lookup from an event's id to the chapter number, or null when it waits for none
 */
function useLearnedIn(slug: string) {
  const { visibility } = usePlanVisibility(slug);
  return (eventId: string): number | null => {
    const chapterCode = visibility?.items[eventId]?.showFrom ?? null;
    if (chapterCode === null) return null;
    const chapter = visibility?.chapters.find((candidate) => candidate.code === chapterCode);
    return chapter?.position ?? null;
  };
}

/** One event's row, with Undo putting it back exactly as it was (the server keeps the row). */
function EventRow({
  event,
  learnedIn,
  props,
}: {
  event: StoryEvent;
  learnedIn: number | null;
  props: TimelineViewProps;
}) {
  return (
    <TimelineEventItem
      event={event}
      learnedIn={learnedIn}
      save={async (change) => props.saveEvent(event.id, change)}
      remove={async () => props.removeEvent(event.id)}
      putBack={props.putBackEvent}
      onRemoved={() => document.getElementById(listId)?.focus()}
    />
  );
}

/**
 * Renders the sorted list (or a line saying it is empty), at most 880 px wide like the board's.
 *
 * @returns the list
 */
export function TimelineView(props: TimelineViewProps) {
  const { t } = useAtlasTranslation();
  const { slug, storyline, labelOf } = props;
  const tellerOf = useTellerOf(storyline);
  const learnedIn = useLearnedIn(slug);
  const items = timelineItems(storyline.chapters, storyline.events);
  return (
    <div className="flex max-w-220 min-w-0 flex-col gap-3">
      {items.length === 0 && (
        <p className="m-0 type-body text-ink-muted">{t('storyline.timeline.empty')}</p>
      )}
      {/* tabIndex -1: the focus can land here after a delete, without adding a tab stop. */}
      <ul
        id={listId}
        tabIndex={-1}
        aria-label={t('storyline.timeline.listLabel')}
        className="m-0 flex list-none flex-col p-0 focus:outline-none"
      >
        {items.map((item) =>
          item.type === 'event' ? (
            <EventRow
              key={`event-${item.event.id}`}
              event={item.event}
              learnedIn={learnedIn(item.event.id)}
              props={props}
            />
          ) : (
            <TimelineChapterItem
              key={`chapter-${item.chapter.code}`}
              slug={slug}
              chapter={item.chapter}
              label={labelOf(item.chapter.code)}
              povName={tellerOf(item.chapter)}
            />
          ),
        )}
      </ul>
    </div>
  );
}

/** What the side column needs. */
export interface TimelineSideProps {
  slug: string;
  storyline: Storyline;
  labelOf: (code: string) => string;
  addEvent: (event: NewStoryEvent) => Promise<void>;
}

/**
 * Renders "Add an event" and "Chapters without a date", for AtlasFrame's right-hand column.
 *
 * @returns the aside with the form and the sky box
 */
export function TimelineSide({ slug, storyline, labelOf, addEvent }: TimelineSideProps) {
  const { t } = useAtlasTranslation();
  return (
    <aside aria-label={t('storyline.timeline.sideLabel')} className="flex min-w-0 flex-col gap-4">
      <AddEventForm onAdd={addEvent} />
      <UndatedChapters
        slug={slug}
        chapters={storyline.chapters}
        undated={undatedChapters(storyline.chapters)}
        labelOf={labelOf}
      />
    </aside>
  );
}
