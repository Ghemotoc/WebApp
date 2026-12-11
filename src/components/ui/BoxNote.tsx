/**
 * BoxNote: a short note in an Isabelline box with an "i" at its start and, where there is one,
 * a quiet button at its end (the kit's `.notice`, boards J15 and J20, NEWLOOK-12b).
 *
 * It is a plain note, never a status or an alert: nothing announces it, it simply sits on the page
 * (an error or a saved state uses Notice instead). The words wrap beside the icon, and the action
 * drops under them on a narrow screen.
 * Inside a box (a form on the Isabelline surface) the note takes the lilac tone, so it still
 * stands apart (board J23, kit `.notice.lilac`).
 * Who uses it: the member's support pages (MySupportPage, NewSupportRequestPage) and moderator
 * mail (NewMailPage).
 * What it calls: ActionIcon.
 */
import type { ReactNode } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';

/** What the note needs. */
export interface BoxNoteProps {
  /** The note's words; a bold lead may come first. */
  children: ReactNode;
  /** A quiet button or link at the end, if any. */
  action?: ReactNode;
  /** 'box' on the white page (the default); 'lilac' when the note sits inside a box. */
  tone?: 'box' | 'lilac';
}

/**
 * Renders the note.
 *
 * @param props.children - the words
 * @param props.action - the quiet button at the end, if any
 * @param props.tone - the box colour: Isabelline on the page, lilac inside a box
 * @returns the box
 */
export function BoxNote({ children, action, tone = 'box' }: BoxNoteProps) {
  const fill = tone === 'lilac' ? 'bg-card-lilac' : 'bg-surface';
  return (
    <div
      className={`flex flex-wrap items-center gap-x-3 gap-y-3 rounded-card ${fill} px-5 py-4 text-ink`}
    >
      <div className="flex min-w-0 flex-[999_1_320px] items-start gap-3">
        {/* The "i" only marks the box as a note; the words carry the meaning. */}
        <ActionIcon name="info" size={20} className="mt-1 shrink-0" />
        <p className="m-0 min-w-0 type-body">{children}</p>
      </div>
      {action}
    </div>
  );
}
