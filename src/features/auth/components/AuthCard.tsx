/**
 * AuthCard: the joining band the password and email screens share (story S1-E2-05; boards H03,
 * H06 and H07, NEWLOOK-11).
 *
 * Board values: the lilac band (JoinBand) with the page's big title and a lead line at the left,
 * and the white card at the right with its own heading (h2) and a short, quieter line under it.
 * The page's one h1 is the band's title, as on the sign-up and log-in pages.
 * Who uses it: ForgotPasswordPage, ResetPasswordPage and ConfirmEmailPage. SignUpPage and
 * SignInPage draw JoinBand themselves, because their band holds more.
 * What it calls: JoinBand and JoinBandTitle.
 */
import type { ReactNode } from 'react';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';

/** The band's words at the left: the big title, one line of it per entry, and the lead. */
export interface AuthBandWords {
  titleLines: string[];
  lead: string;
}

/** What the page shows. */
interface AuthCardProps {
  /** The browser tab's title. */
  documentTitle: string;
  /** The band's big title and lead line. */
  band: AuthBandWords;
  /** The card's heading, which also names the card for screen readers. */
  heading: string;
  /** The line under the card's heading, if any. */
  intro?: string;
  children: ReactNode;
}

/**
 * Renders the band with the card.
 *
 * @returns the page
 */
export function AuthCard({ documentTitle, band, heading, intro, children }: AuthCardProps) {
  const card = (
    <>
      <div className="flex flex-col gap-2">
        <h2 className="m-0 type-title break-words">{heading}</h2>
        {intro !== undefined && <p className="m-0 type-body text-ink-muted">{intro}</p>}
      </div>
      {children}
    </>
  );
  return (
    <>
      <title>{documentTitle}</title>
      <JoinBand
        intro={<JoinBandTitle lines={band.titleLines} lead={band.lead} />}
        card={card}
        cardLabel={heading}
      />
    </>
  );
}
