/**
 * AtlasEmptyBox: the dashed box Story Atlas shows where nothing is open or nothing exists yet: an
 * icon, a line in bold and a line under it (S1-E3-23; Sasha, DESIGN, 25 Dec 2026).
 *
 * It holds no button: the page's one main button ("New character", "New entry") is already at the
 * top, and the second line names it or says how little is needed. Characters adds a link to a guide.
 * On a phone it is only as tall as its words, so the second line never hides behind the tab bar.
 * Who shows it: CharactersPage (no character open, or none yet) and BiblePage (no entry open).
 * What it calls: ActionIcon.
 */
import type { ReactNode } from 'react';

import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';

/** What the box needs. */
export interface AtlasEmptyBoxProps {
  icon: ActionIconName;
  /** The line in bold, already translated. */
  title: string;
  /** The line under it, already translated. */
  note: string;
  /** A quiet link under the lines, or nothing (S1-E21-04). */
  link?: ReactNode;
}

/**
 * Renders the box.
 *
 * @returns the box
 */
export function AtlasEmptyBox({ icon, title, note, link }: AtlasEmptyBoxProps) {
  return (
    <div className="flex flex-col items-center justify-center gap-2 rounded-card border border-dashed border-control-border px-6 py-10 text-center min-[640px]:min-h-80 min-[1024px]:min-h-130">
      <ActionIcon name={icon} size={24} />
      <p className="m-0 type-label font-semibold text-ink-heading">{title}</p>
      <p className="m-0 type-meta">{note}</p>
      {link}
    </div>
  );
}
