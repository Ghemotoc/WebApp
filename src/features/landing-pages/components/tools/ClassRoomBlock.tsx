/**
 * ClassRoomBlock: a class space as its teacher sees it (S1-E11-96; the drawing of 23 Dec 2026): the
 * class's name, one assignment with its due date and what each student has handed in. Every word
 * comes from the CMS; the people are pen names staff made up, so no avatar is asked for.
 * Who shows it: ToolHero, through ToolBlockView. What it calls: parseStudents and PersonAvatar.
 */
import { useId } from 'react';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { parseStudents } from '../../lib/classLines';

/**
 * Renders the class.
 *
 * @returns the section, named by the class
 */
export function ClassRoomBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const headingId = useId();
  return (
    <section
      aria-labelledby={headingId}
      className="flex min-w-0 flex-col gap-4 rounded-card bg-paper p-4 sm:p-10"
    >
      <div className="flex flex-wrap items-baseline justify-between gap-x-6 gap-y-1">
        <h2 id={headingId} className="m-0 type-heading text-ink-heading">
          {wordsOf(block, language, 'heading')}
        </h2>
        <span className="type-meta text-ink-muted">{wordsOf(block, language, 'room_meta')}</span>
      </div>
      {/* Step 1: the assignment. */}
      <div className="flex flex-col gap-1 rounded-field bg-card-lilac p-5">
        <h3 className="m-0 type-subheading text-ink-heading">
          {wordsOf(block, language, 'task_title')}
        </h3>
        <p className="m-0 flex flex-wrap gap-x-2 type-body">
          <span className="font-semibold text-accent">{wordsOf(block, language, 'task_due')}</span>{' '}
          <span className="text-on-card">{wordsOf(block, language, 'task_reminder')}</span>
        </p>
      </div>
      {/* Step 2: who handed it in. */}
      <ul className="m-0 list-none divide-y divide-hairline p-0">
        {parseStudents(wordsOf(block, language, 'student_lines')).map((student) => (
          <li
            key={student.name}
            className="flex flex-wrap items-center justify-between gap-x-6 gap-y-1 py-3"
          >
            <span className="flex min-w-0 items-center gap-3 type-label font-semibold text-ink-heading">
              <PersonAvatar name={student.name} handle={null} size="about" />
              {student.name}
            </span>{' '}
            <span className="type-meta text-ink-muted">{student.state}</span>
          </li>
        ))}
      </ul>
    </section>
  );
}
