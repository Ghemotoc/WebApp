/**
 * SettingsPageHead: the title row of a page that sits inside Settings' frame but has an address
 * of its own (NEWLOOK-12b, kit `.setsub`, boards J15, J20 and J21 for support requests, J22, J23
 * and J24 for moderator mail): the title in the heading size beside an optional main button
 * ("Ask for help", "Write to the moderators"), then one meta line under them.
 *
 * The title is an h2: the page's h1 is "Settings" in the side column, as drawn.
 * Who uses it: the member's support and moderator mail pages. What it calls: nothing.
 */
import type { ReactNode } from 'react';

/** What the row needs. */
export interface SettingsPageHeadProps {
  title: string;
  /** The main button beside the title, if any. */
  action?: ReactNode;
  /** The meta line under the title: words or a MetaLine. */
  children: ReactNode;
}

/**
 * Renders the title row.
 *
 * @returns the header
 */
export function SettingsPageHead({ title, action, children }: SettingsPageHeadProps) {
  return (
    <header className="flex min-w-0 flex-col gap-2">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <h2 className="m-0 min-w-0 type-title break-words text-ink-heading">{title}</h2>
        {action}
      </div>
      {children}
    </header>
  );
}
