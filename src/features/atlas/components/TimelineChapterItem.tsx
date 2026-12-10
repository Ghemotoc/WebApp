/**
 * TimelineChapterItem: a dated chapter on the timeline (story S1-E17-20; redrawn by user stories
 * bundle 6, story 6.10, board E29: "Chapters are edited in the editor").
 *
 * "Chapter", then its label and title as an underlined link to the chapter in the writing view, and
 * a meta line saying who tells it, with "draft" while readers can't see it yet. Its place comes
 * from the In-world date and Sort value in its plan, which the editor holds, so its "…" More menu
 * (drawn on every row of board E29) has one item: Open in the editor.
 * Who uses it: TimelineView. What it calls: TimelineRow and RowMoreMenu.
 */
import { Link, useNavigate } from 'react-router';

import type { StorylineChapter } from '../api/storyline';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { RowMoreMenu } from './RowMoreMenu';
import { TimelineRow } from './TimelineRow';

/** What the item needs. */
export interface TimelineChapterItemProps {
  slug: string;
  chapter: StorylineChapter;
  /** "Chapter 1", "Prologue" … */
  label: string;
  /** Who tells it: the Narrator, a character's name, or null while nobody does. */
  povName: string | null;
}

/**
 * Renders the chapter's row.
 *
 * @returns the list item
 */
export function TimelineChapterItem({ slug, chapter, label, povName }: TimelineChapterItemProps) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const editorAddress = `/write/s/${slug}/c/${chapter.code}`;
  const title = chapter.title === '' ? t('storyline.board.untitled') : chapter.title;
  // The meta line: "Told by Mara Rus" (board E29), with "draft" after it until it is published.
  const facts: string[] = [];
  if (povName !== null) facts.push(t('storyline.board.toldBy', { name: povName }));
  if (chapter.status !== 'published') facts.push(t('storyline.timeline.draft'));
  return (
    <TimelineRow
      kind="chapter"
      date={chapter.worldDate}
      sortValue={chapter.worldSort}
      end={
        <RowMoreMenu
          isCompact
          label={t('storyline.timeline.more', { title: `${label}: ${title}` })}
          items={[
            {
              key: 'open',
              label: t('storyline.timeline.openInEditor'),
              onSelect: () => void navigate(editorAddress),
            },
          ]}
        />
      }
    >
      <Link
        to={editorAddress}
        className="self-start type-label font-semibold break-words text-ink-heading underline"
      >
        {label}: {title}
      </Link>
      {facts.length > 0 && (
        <p className="m-0 type-meta break-words text-ink-muted">{facts.join(' · ')}</p>
      )}
    </TimelineRow>
  );
}
