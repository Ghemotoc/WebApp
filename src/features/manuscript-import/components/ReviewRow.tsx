/**
 * ReviewRow: one found chapter on the review page, with its menu (story S1-E3-31, board D25).
 *
 * The row shows the chapter's words and first words, so that one without a title can be told apart.
 * A chapter that is left out turns muted and offers "Put back"; one that is too long says so and
 * gets its own "Split in two".
 * Who shows it: ReviewStep. What it calls: the changes of useReview.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { MetaLine } from '@/components/ui/MetaLine';
import { MoreMenu, type MoreMenuItem } from '@/components/ui/MoreMenu';
import { useWritingLanguage } from '@/lib/writing-language';
import { MAXIMUM_CHAPTER_CHARACTERS } from '@/schemas/chapter';

import type { Review } from '../hooks/useReview';
import { chapterAbove, isTooLong, type ReviewChapter } from '../lib/reviewChapters';
import { splitPointsOf } from '../lib/splitChapter';
import { useImportTranslation } from '../registerManuscriptImportTranslations';

import { ChapterLine } from './ChapterLine';
import { RenameField } from './RenameField';

/** The 36 px "…" of the Chapters page. */
const MENU_BUTTON_CLASS =
  'grid size-9 cursor-pointer place-items-center rounded-field border border-control-border bg-field text-ink-heading hover:bg-tint';

/** What the row needs. */
interface ReviewRowProps {
  chapter: ReviewChapter;
  number: number;
  review: Review;
  /** True when Save was pressed and this chapter stood in the way. */
  mustSplit: boolean;
}

/** The line under the title: left out, too long, or the chapter's words and how it begins. */
function RowFacts({ chapter }: { chapter: ReviewChapter }) {
  const { t } = useImportTranslation();
  const writingLanguage = useWritingLanguage();
  const words = t('counted.words', { count: chapter.words });
  if (chapter.isLeftOut) {
    return <MetaLine facts={[{ text: t('review.leftOut'), kind: 'state' }, { text: words }]} />;
  }
  if (isTooLong(chapter)) {
    const counts = { count: chapter.body.length, limit: MAXIMUM_CHAPTER_CHARACTERS };
    return <MetaLine facts={[{ text: t('counted.tooLong', counts), kind: 'state' }]} />;
  }
  // By hand, because the first words are in the story's language, not the page's. One running line,
  // so that on a phone the words wrap after the dot and not under it.
  return (
    <ul className="meta-line block! *:inline">
      <li>{words}</li>
      {chapter.firstWords !== '' && (
        <li {...writingLanguage} className="wrap-anywhere">
          {chapter.firstWords}
        </li>
      )}
    </ul>
  );
}

/** The menu's entries; "Join" needs a chapter above and "Split" a second paragraph. */
function useMenuItems(
  { chapter, review }: Pick<ReviewRowProps, 'chapter' | 'review'>,
  onRename: () => void,
): MoreMenuItem[] {
  const { t } = useImportTranslation();
  const { id } = chapter;
  const canJoin = chapterAbove(review.chapters, id) !== undefined;
  const canSplit = splitPointsOf(chapter.blocks).length > 0;
  const join = { key: 'join', label: t('review.join'), onSelect: () => review.join(id) };
  const split = { key: 'split', label: t('review.split'), onSelect: () => review.openSplit(id) };
  return [
    {
      key: 'rename',
      label: t('review.rename'),
      icon: <ActionIcon name="pen" size={18} />,
      onSelect: onRename,
    },
    ...(canJoin ? [{ ...join, icon: <ActionIcon name="join" size={18} /> }] : []),
    ...(canSplit ? [{ ...split, icon: <ActionIcon name="split" size={18} /> }] : []),
    {
      key: 'leaveOut',
      label: t('review.leaveOut'),
      icon: <ActionIcon name="minus" size={18} />,
      onSelect: () => review.leaveOut(id),
    },
  ];
}

/** The buttons at the right of a row. */
function RowButtons(props: ReviewRowProps & { title: string; onRename: () => void }) {
  const { t } = useImportTranslation();
  const { chapter, review } = props;
  const items = useMenuItems(props, props.onRename);
  if (chapter.isLeftOut) {
    return (
      <Button variant="text" onClick={() => review.putBack(chapter.id)}>
        <ActionIcon name="undo" size={18} />
        {t('review.putBack')}
      </Button>
    );
  }
  return (
    <>
      {isTooLong(chapter) && (
        <Button
          data-split
          size="small"
          variant="secondary"
          aria-describedby={props.mustSplit ? `split-first-${chapter.id}` : undefined}
          onClick={() => review.openSplit(chapter.id)}
        >
          <ActionIcon name="split" size={18} />
          {t('review.split')}
        </Button>
      )}
      <MoreMenu
        label={t('import.reader.more', { title: props.title })}
        items={items}
        triggerClassName={MENU_BUTTON_CLASS}
      />
    </>
  );
}

/**
 * Renders the row.
 *
 * @returns the list item
 */
export function ReviewRow(props: ReviewRowProps) {
  const { t } = useImportTranslation();
  const { chapter, number, review } = props;
  const [isRenaming, setIsRenaming] = useState(false);
  const untitled = t('review.untitled', { number });
  const title = chapter.title === '' ? untitled : chapter.title;
  /** Ends the renaming; review.rename() then puts the focus back on "…". */
  const keep = (newTitle: string) => {
    setIsRenaming(false);
    review.rename(chapter.id, newTitle);
  };
  return (
    <ChapterLine
      id={chapter.id}
      number={number}
      isMuted={chapter.isLeftOut}
      title={
        isRenaming ? (
          <RenameField
            label={`${t('review.rename')}: ${title}`}
            title={chapter.title}
            placeholder={untitled}
            onKeep={keep}
            onCancel={() => keep(chapter.title)}
          />
        ) : (
          title
        )
      }
      end={<RowButtons {...props} title={title} onRename={() => setIsRenaming(true)} />}
    >
      <RowFacts chapter={chapter} />
      {props.mustSplit && (
        <p
          id={`split-first-${chapter.id}`}
          role="alert"
          className="m-0 flex items-start gap-2 type-body text-destructive"
        >
          <ActionIcon name="info" size={16} className="mt-1 shrink-0" />
          {t('review.splitFirst')}
        </p>
      )}
    </ChapterLine>
  );
}
