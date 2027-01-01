/**
 * ChapterLine: the shared shape of a chapter's row in an import: its number, its title, a line of
 * facts and what stands at the right (story S1-E3-31, boards D25 and D27; the row of the Chapters
 * page without its drag mark).
 *
 * Who uses it: ReviewRow and SaveStep.
 */
import type { ReactNode } from 'react';

import { cn } from '@/lib/utils';

/** What the row needs. */
interface ChapterLineProps {
  id: string;
  number: number;
  /** The title, or the field that renames it. */
  title: ReactNode;
  /** True for a chapter that is left out. */
  isMuted?: boolean;
  /** Under the title. */
  children: ReactNode;
  /** At the right: the row's buttons, or its tick. */
  end?: ReactNode;
}

/**
 * Renders the row.
 *
 * @returns the list item
 */
export function ChapterLine(props: ChapterLineProps) {
  const inkClass = props.isMuted === true ? 'text-ink-muted' : 'text-ink';
  return (
    <li
      data-chapter={props.id}
      className="flex flex-wrap items-center gap-x-4 gap-y-2 border-b border-hairline px-1 py-3"
    >
      <span
        className={cn(
          'w-7 flex-none type-subheading',
          props.isMuted === true ? 'text-ink-muted' : 'text-ink-heading',
        )}
      >
        {props.number}
      </span>
      <div className="flex min-w-0 flex-[1_1_200px] flex-col gap-1">
        {typeof props.title === 'string' ? (
          <p className={cn('m-0 type-label font-semibold wrap-anywhere', inkClass)}>
            {props.title}
          </p>
        ) : (
          props.title
        )}
        {props.children}
      </div>
      {props.end !== undefined && <div className="flex items-center gap-2">{props.end}</div>}
    </li>
  );
}
