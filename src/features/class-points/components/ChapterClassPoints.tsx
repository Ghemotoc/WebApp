/**
 * ChapterClassPoints: class points at the end of a chapter shared with a class (bundle
 * CLASS-POINTS, part 1; stories S1-E8-13 and S1-E8-14; bundle BOOKS-8, boards G05-ClassGive and
 * G06-ClassReceived, user stories 8.5 and 8.6; the new look, NEWLOOK-10, the kit's .clgive,
 * .clgot, .clteach and .clalso).
 *
 * What it shows depends on who reads the chapter, and the database decides which:
 * - a classmate (board G05): a yellow box with "Give class points", who sees what, the form
 *   (GivePointsForm) and, at its foot, "How class points work: …" in small type;
 * - the writer (board G06): an Isabelline box with "Points this chapter received" and "Only you
 *   see this box." at the right, the tiles and notes (ReceivedPoints); under the box, "About these
 *   points" and "Open the threads";
 * - the teacher (board G10, BOOKS-8 part 8b, user story 8.10): an Isabelline box with "Teacher
 *   points" and the form, or why they are locked once a competition the writer entered is
 *   published; at its foot, over a line, "Class points on this chapter": how many and how many
 *   notes, never who gave them, and "Open class points".
 * Anyone else, and any chapter outside a class with points on, gets nothing at all.
 * The boards draw the writer's box above the chapter; it stays at the chapter's end for every
 * role, loaded only when the reader gets near it, so the chapter reader's first download never
 * grows (docs/board-fixes.md, BOOKS-8).
 * Who shows it: ChapterClassPointsWhenNear, at the end of the chapter reader.
 * What it calls: useChapterClassPoints → class_chapter_points(), which also records that a
 * classmate opened the chapter (points follow reading, criterion 4).
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';

import type { ChapterClassPoints as ChapterPoints } from '../api/classPoints';
import { useChapterClassPoints } from '../hooks/useClassPoints';
import { useClassPointsTranslation } from '../registerClassPointsTranslations';

import { GivePointsForm } from './GivePointsForm';
import { ReceivedPoints } from './ReceivedPoints';
import { TeacherPointsForm } from './TeacherPointsForm';

/**
 * The part for a classmate: the form, or why there is none.
 *
 * @returns the form or a line
 */
function ClassmatePart({ chapterId, points }: { chapterId: string; points: ChapterPoints }) {
  const { t } = useClassPointsTranslation();
  if (points.giving === null) return null;
  if (points.isLocked) return <p className="m-0 type-body">{t('chapter.give.locked')}</p>;
  if (!points.giving.canGive)
    return <p className="m-0 type-body">{t('chapter.give.notOffered')}</p>;
  return <GivePointsForm chapterId={chapterId} giving={points.giving} />;
}

/**
 * The foot of the classmate's box (board G05): how class points work, in one small line.
 *
 * @param props.points - the chapter's class points
 * @returns the line, or null when the reader can't give points
 */
function ClassmateFoot({ points }: { points: ChapterPoints }) {
  const { t } = useClassPointsTranslation();
  if (points.giving === null) return null;
  return (
    <p className="m-0 max-w-none type-meta">
      {t('chapter.how.line', { budget: points.giving.budget, cap: points.giving.cap })}
    </p>
  );
}

/**
 * The part for the teacher (board G10, BOOKS-8b): the form, or why the points can't change (the
 * class is locked, or a competition the writer entered is published).
 *
 * @returns the form or a line
 */
function TeacherPart({ chapterId, points }: { chapterId: string; points: ChapterPoints }) {
  const { t } = useClassPointsTranslation();
  if (points.isTeacherLocked) {
    return (
      <div className="flex flex-col gap-2">
        {points.teacher !== null && (
          <p className="m-0 type-label text-ink-heading">
            {t('chapter.teacher.shown', { points: points.teacher.points })}
          </p>
        )}
        <p className="m-0 type-body text-ink-muted">{t('chapter.teacher.lockedLine')}</p>
      </div>
    );
  }
  return (
    <div className="flex flex-col gap-4">
      {points.isLocked ? (
        <p className="m-0 text-ink-muted">{t('chapter.give.locked')}</p>
      ) : (
        <TeacherPointsForm
          kind="chapter"
          targetId={chapterId}
          current={points.teacher}
          max={points.teacherMax}
          areNotesOn={points.areNotesOn}
          noteMax={points.teacherNoteMax}
        />
      )}
    </div>
  );
}

/** The heading and line at the top of the box, for each role. */
const headings = {
  classmate: { title: 'chapter.give.title', line: 'chapter.give.intro' },
  writer: { title: 'chapter.received.title', line: 'chapter.received.onlyYou' },
  teacher: { title: 'chapter.teacher.title', line: null },
} as const;

/**
 * Each role's box (boards G05, G06 and G10): the classmate's is yellow with the dark words on it,
 * the writer's and the teacher's are the Isabelline box.
 */
const boxLooks = {
  classmate: { box: 'bg-card-yellow text-on-card', title: 'text-on-card', line: '' },
  writer: { box: 'bg-surface', title: 'text-ink-heading', line: 'text-ink-muted' },
  teacher: { box: 'bg-surface', title: 'text-ink-heading', line: 'text-ink-muted' },
} as const;

/**
 * The foot of the teacher's box (board G10, the kit's .clalso): over a line, how many class points
 * and notes the chapter got, never who gave them, and the way to the class points table.
 *
 * @param props.points - the chapter's class points
 * @returns the section
 */
function TeacherFoot({ points }: { points: ChapterPoints }) {
  const { t } = useClassPointsTranslation();
  const total = points.received?.total ?? 0;
  const notes = points.received?.noteCount ?? 0;
  return (
    <section
      aria-labelledby="class-points-on-chapter"
      className="flex flex-col items-start gap-2 border-t border-hairline pt-4"
    >
      <h3 id="class-points-on-chapter" className="m-0 type-body font-semibold text-ink-heading">
        {t('chapter.teacher.onChapterTitle')}
      </h3>
      <p className="m-0 type-body text-ink">
        {t('chapter.teacher.onChapterPoints', { count: total })}{' '}
        {t('chapter.teacher.onChapterNotes', { count: notes })}
      </p>
      <Link
        to={`/spaces/${points.classSlug}/points`}
        className={buttonClassName({ variant: 'secondary', size: 'small' })}
      >
        {t('card.openTable')}
      </Link>
    </section>
  );
}

/**
 * What goes in the box under its heading, for each role.
 *
 * @param props.chapterId - the chapter's row ID
 * @param props.points - the chapter's class points
 * @returns the role's part and its foot
 */
function BoxContents({ chapterId, points }: { chapterId: string; points: ChapterPoints }) {
  if (points.role === 'writer') return <ReceivedPoints points={points} />;
  if (points.role === 'teacher') {
    return (
      <>
        <TeacherPart chapterId={chapterId} points={points} />
        <TeacherFoot points={points} />
      </>
    );
  }
  return (
    <>
      <ClassmatePart chapterId={chapterId} points={points} />
      <ClassmateFoot points={points} />
    </>
  );
}

/**
 * Under the writer's box (board G06, the kit's .lbox): what teacher points are and the way to the
 * class threads.
 *
 * @param props.points - the chapter's class points
 * @returns the section, or null for anyone but the writer
 */
function UnderTheBox({ points }: { points: ChapterPoints }) {
  const { t } = useClassPointsTranslation();
  if (points.role !== 'writer') return null;
  return (
    <section
      aria-labelledby="class-points-about"
      className="flex flex-col gap-2 rounded-card border border-border bg-paper p-6"
    >
      <h3 id="class-points-about" className="m-0 type-card-title text-ink-heading">
        {t('chapter.about.title')}
      </h3>
      <p className="m-0 type-body text-ink">{t('chapter.about.body')}</p>
      <Link
        to={`/spaces/${points.classSlug}`}
        className="w-fit py-2 type-body font-semibold text-link underline"
      >
        {t('chapter.about.openThreads')}
      </Link>
    </section>
  );
}

/**
 * Renders the section, or nothing when the chapter has no class points for this reader.
 *
 * @param props.chapterId - the chapter's row ID
 * @returns the box and the lines under it
 */
export function ChapterClassPoints({ chapterId }: { chapterId: string }) {
  const { t } = useClassPointsTranslation();
  const read = useChapterClassPoints(chapterId);
  if (read.isError) return <Notice tone="error">{t('card.loadFailed')}</Notice>;
  const points = read.data;
  if (points === undefined || points === null) return null;
  const heading = headings[points.role];
  const look = boxLooks[points.role];
  return (
    <div className="flex flex-col gap-8 font-body">
      <section
        aria-labelledby="chapter-class-points-heading"
        className={`flex flex-col gap-4 rounded-card p-6 ${look.box}`}
      >
        <header className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
          <h2 id="chapter-class-points-heading" className={`m-0 type-heading ${look.title}`}>
            {t(heading.title)}
          </h2>
          {heading.line !== null && (
            <p
              className={
                points.role === 'writer'
                  ? `m-0 type-meta ${look.line}`
                  : `m-0 basis-full type-body ${look.line}`
              }
            >
              {t(heading.line, { name: points.className })}
            </p>
          )}
        </header>
        <BoxContents chapterId={chapterId} points={points} />
      </section>
      <UnderTheBox points={points} />
    </div>
  );
}
