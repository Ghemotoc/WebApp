/**
 * The arrows and the drag mark on a story's Chapters page, 18 px (board D03 of the website new look,
 * NEWLOOK-7a; story S1-E3-04; from Phosphor since S1-E16-63). Each is hidden from screen readers; the
 * button around it carries the name. The plus and the three dots come from ActionIcon.
 * Who uses it: ChapterRowActions (the arrows) and ManagedChapterRow (the drag mark).
 * What it calls: PhosphorIcon.
 */
import { PhosphorIcon } from '@/components/icons/PhosphorIcon';
import { editorDrawings } from '@/components/icons/phosphor/editorDrawings';

/** An arrow head pointing up: "Move chapter 3 earlier" (board D03). */
export function ArrowEarlierIcon() {
  return <PhosphorIcon drawing={editorDrawings.earlier} size={18} />;
}

/** An arrow head pointing down: "Move chapter 3 later" (board D03). */
export function ArrowLaterIcon() {
  return <PhosphorIcon drawing={editorDrawings.later} size={18} />;
}

/** The drag mark at the start of a row: one short line (board D03). The row is what drags. */
export function DragLineIcon() {
  return <PhosphorIcon drawing={editorDrawings.dragLine} size={18} />;
}
