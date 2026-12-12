/**
 * SettingsBox: one box of a settings page in the new look (kit `.setcard`; boards F07 and F10):
 * an Isabelline box with 16 px corners, its heading, a meta line under it, then its rows with a
 * hairline above each (kit `.setrow`).
 *
 * The box is a section named by its heading, with an id the side menu links to; it keeps clear of
 * the top of the window when the menu scrolls to it. Under 1,024 px the phone header's pills float
 * over the top 68 px of the page, so the box stops 160 px down there: what sits just above it (the
 * Legal centre link above Delete account) stays clear of the pills and can still be tapped (WCAG
 * 2.5.8 target size; Mac run of NEWLOOK-12a). Who uses it: the space and class forms (NEWLOOK-9b,
 * NEWLOOK-10), the Settings page groups (NEWLOOK-12a) and story settings. What it calls: nothing.
 */
import type { ReactNode } from 'react';

/** What a box needs. */
export interface SettingsBoxProps {
  /** The section's id, the side menu's link target ("space-about"). */
  id: string;
  heading: string;
  /** The meta line under the heading; left out when the board draws none. */
  hint?: string;
  children: ReactNode;
}

/**
 * Renders the box.
 *
 * @returns the section
 */
export function SettingsBox({ id, heading, hint, children }: SettingsBoxProps) {
  return (
    <section
      id={id}
      aria-labelledby={`${id}-heading`}
      className="flex min-w-0 scroll-mt-6 flex-col max-lg:scroll-mt-40 gap-3 rounded-card bg-surface px-6 py-6"
    >
      <div className="flex flex-col gap-1">
        <h2 id={`${id}-heading`} className="m-0 type-heading">
          {heading}
        </h2>
        {hint !== undefined && <p className="m-0 type-meta text-ink-muted">{hint}</p>}
      </div>
      {/* The rows: a hairline above each, 16 px of room around it (kit .setrow). */}
      <div className="flex min-w-0 flex-col [&>*]:border-t [&>*]:border-hairline [&>*]:py-4">
        {children}
      </div>
    </section>
  );
}
