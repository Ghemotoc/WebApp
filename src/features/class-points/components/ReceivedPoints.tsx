/**
 * ReceivedPoints: what the writer sees about class points on their own chapter (bundle
 * CLASS-POINTS, part 1; story S1-E8-13 criterion 7; bundle BOOKS-8, board G06-ClassReceived,
 * user story 8.6; the new look, NEWLOOK-10, the kit's .clstat, .clnoteq and .clmates).
 *
 * What it shows (board G06): two coloured tiles side by side, sky "Class points 9 from
 * classmates" and yellow "Teacher points 7 out of 10" with ten squares; the teacher's note in a
 * white box; "Notes from classmates · 3" as rows, each with Report; and the line on who sees what.
 * Never who gave or wrote anything, and never anyone else's points.
 * Who shows it: ChapterClassPoints, for the chapter's writer. What it calls: ReportButton and
 * TeacherNoteCard.
 */
import { ReportButton } from '@/features/reporting/components/ReportButton';

import type { ChapterClassPoints } from '../api/classPoints';
import { useClassPointsTranslation } from '../registerClassPointsTranslations';

import { TeacherNoteCard } from './TeacherNoteCard';

/**
 * One tile: a label, a big number (or words when there is none yet), a line under it and, for
 * the teacher's points, the squares. The tile is a named group, so a screen reader hears
 * "Class points, 9, from classmates".
 *
 * @param props.label - what the tile counts
 * @param props.value - the number, or the words when there is none
 * @param props.under - the line under it
 * @param props.colourClassName - the tile's colour (sky or yellow, the kit's .cc-sky, .cc-yellow)
 * @param props.children - anything under the line (the squares)
 * @returns the tile
 */
function Figure({
  label,
  value,
  under,
  colourClassName,
  children,
}: {
  label: string;
  value: string;
  under: string;
  colourClassName: string;
  children?: React.ReactNode;
}) {
  return (
    <div
      role="group"
      aria-label={label}
      className={`flex flex-col rounded-field px-5 py-4 text-on-card ${colourClassName}`}
    >
      <span className="type-label font-semibold">{label}</span>
      <span className="font-heading type-title font-semibold">{value}</span>
      <span className="type-meta">{under}</span>
      {children}
    </div>
  );
}

/**
 * The teacher's points as squares (board G06): one a point, given ones filled, the rest a dashed
 * outline; one picture for screen readers ("7 of 10 teacher points").
 *
 * @param props.points - the teacher's points
 * @param props.max - the most a teacher may give
 * @returns the row of squares
 */
function TeacherSquares({ points, max }: { points: number; max: number }) {
  const { t } = useClassPointsTranslation();
  const squares = Array.from({ length: max }, (_, index) => index < points);
  return (
    <div
      role="img"
      aria-label={t('chapter.received.teacherSquares', { points, max })}
      className="mt-2 flex flex-wrap gap-1"
    >
      {squares.map((isGiven, index) => (
        <span
          key={index}
          className={
            isGiven
              ? 'size-4 rounded-cover bg-chip-on'
              : 'size-4 rounded-cover border border-dashed border-on-card'
          }
        />
      ))}
    </div>
  );
}

/**
 * The classmates' notes as rows, each with its Report button (the kit's .clmates).
 *
 * @param props.notes - the notes, without names
 * @returns the heading and the list
 */
function ClassmateNotes({ notes }: { notes: { id: string; note: string }[] }) {
  const { t } = useClassPointsTranslation();
  return (
    <div className="flex flex-col gap-2">
      <h3 className="m-0 type-body font-semibold text-ink-heading">
        {t('chapter.received.notesHeading', { count: notes.length })}
      </h3>
      <ul className="m-0 flex list-none flex-col border-t border-hairline p-0">
        {notes.map((note) => (
          <li
            key={note.id}
            className="flex flex-wrap items-baseline justify-between gap-4 border-b border-hairline py-2"
          >
            <span className="min-w-0 flex-1 type-body text-ink [overflow-wrap:anywhere]">
              {t('chapter.quoted', { text: note.note })}
            </span>
            <ReportButton
              itemType="class_point_note"
              itemReference={note.id}
              itemLabel={t('chapter.received.reportNote')}
            />
          </li>
        ))}
      </ul>
    </div>
  );
}

/**
 * Renders the writer's view.
 *
 * @param props.points - the chapter's class points, as the writer may see them
 * @returns the two tiles, the teacher's note, the classmates' notes and the line under them
 */
export function ReceivedPoints({ points }: { points: ChapterClassPoints }) {
  const { t } = useClassPointsTranslation();
  const received = points.received ?? { total: 0, notes: [] };
  const teacherValue =
    points.teacher === null ? t('chapter.received.noneYet') : String(points.teacher.points);
  return (
    <div className="flex flex-col gap-4">
      <div className="grid grid-cols-2 gap-3">
        <Figure
          label={t('chapter.received.classPoints')}
          value={String(received.total)}
          under={t('chapter.received.fromClassmates')}
          colourClassName="bg-card-sky"
        />
        <Figure
          label={t('chapter.received.teacherPoints')}
          value={teacherValue}
          under={t('chapter.received.outOf', { max: points.teacherMax })}
          colourClassName="bg-card-yellow"
        >
          {points.teacher !== null && (
            <TeacherSquares points={points.teacher.points} max={points.teacherMax} />
          )}
        </Figure>
      </div>
      {points.teacher?.note != null && (
        <TeacherNoteCard teacherPointsId={points.teacher.id} note={points.teacher.note} />
      )}
      {received.notes.length > 0 && <ClassmateNotes notes={received.notes} />}
      <p className="m-0 max-w-none type-meta text-ink-muted">{t('chapter.received.footnote')}</p>
    </div>
  );
}
