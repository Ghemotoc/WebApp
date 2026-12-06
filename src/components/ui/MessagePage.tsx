/**
 * MessagePage: the new look's page that says one thing (NEWLOOK-5b, the kit's .msgpage; first
 * drawn on board B11): centred in a 640 px column, a 72 px lilac round with a line icon, the
 * heading (the title style on phones and tablets, display from 1024 px), one line in the lead
 * type and a row of buttons.
 *
 * Who uses it: UnavailableHereNotice (board B11); other one-message pages as their bundles redraw
 * them.
 * What it calls: nothing; the caller passes the icon, the words and the buttons.
 */
import type { ReactNode } from 'react';

/** What the page needs. */
export interface MessagePageProps {
  /** The line icon in the round, drawn at 32 px (ActionIcon), hidden from screen readers. */
  icon: ReactNode;
  /** The page's one heading. */
  title: string;
  /** The line under it. */
  lead: string;
  /** The buttons: the one main button first, then the quiet ones. */
  children: ReactNode;
}

/**
 * Renders the message.
 *
 * @returns the centred column with the round, the heading, the lead and the buttons
 */
export function MessagePage({ icon, title, lead, children }: MessagePageProps) {
  return (
    <div className="mx-auto flex w-full max-w-[640px] flex-col items-center gap-5 pt-12 pb-10 text-center lg:pt-24">
      <span
        aria-hidden="true"
        className="inline-flex size-[72px] items-center justify-center rounded-full bg-hero text-ink-heading"
      >
        {icon}
      </span>
      <h1 className="m-0 type-title text-ink-heading lg:type-display">{title}</h1>
      <p className="m-0 type-lead text-ink">{lead}</p>
      <div className="flex flex-wrap items-center justify-center gap-3">{children}</div>
    </div>
  );
}
