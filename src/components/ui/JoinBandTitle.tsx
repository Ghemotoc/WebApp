/**
 * JoinBandTitle: the big title and lead line at the left of a joining page (NEWLOOK-11; boards
 * H03 to H16, kit `.hjl h1` and `.hjl .lead`).
 *
 * What it draws: the page's one h1, one line of it per entry ("Locked" / "out?"), then the lead
 * line under it. The lines stack as on the boards, with a space between them so the title reads
 * as one sentence when it is copied or read aloud.
 * Who uses it: the joining pages that sit in JoinBand (auth's AuthCard, the age check, the
 * parent pages, the teacher confirmation).
 * What it calls: joinBandStyles for the shared type.
 */
import { joinLeadClasses, joinTitleClasses } from './joinBandStyles';

/** What JoinBandTitle takes. */
export interface JoinBandTitleProps {
  /** The title, one entry per line. */
  lines: string[];
  /** The lead line under the title. */
  lead: string;
}

/**
 * Renders the title and the lead.
 *
 * @param props - see JoinBandTitleProps
 * @returns the h1 and the lead paragraph
 */
export function JoinBandTitle({ lines, lead }: JoinBandTitleProps) {
  return (
    <>
      <h1 className={joinTitleClasses}>
        {lines.map((line, index) => (
          <span key={line} className="block">
            {/* A space between the lines, so the title reads as one sentence when copied. */}
            {index > 0 && ' '}
            {line}
          </span>
        ))}
      </h1>
      <p className={joinLeadClasses}>{lead}</p>
    </>
  );
}
