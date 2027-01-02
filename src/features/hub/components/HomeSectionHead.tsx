/**
 * HomeSectionHead: the heading row of a Home section (NEWLOOK-3, board A01 of the website new
 * look, kit .sh): the heading on the left and one text link on the right ("View 12", "Inbox",
 * "Library"), on one baseline.
 *
 * Literata 28/34 (type-h2). The side groups are Boxes with their own title row (S1-E20-11).
 * Who shows it: HomeSaying and HomeSinceLastVisit.
 * What it calls: Link.
 */
import { Link } from 'react-router';

/** What the row shows. */
export interface HomeSectionHeadProps {
  /** The heading's id, which its section points at with aria-labelledby. */
  headingId: string;
  heading: string;
  /** Where the link at the right goes, or nothing for no link. */
  linkTo?: string;
  linkWords?: string;
}

/**
 * Renders the row.
 *
 * @returns the heading and its link
 */
export function HomeSectionHead({ headingId, heading, linkTo, linkWords }: HomeSectionHeadProps) {
  return (
    // The link may take two lines: a long German one pushed the page sideways (S1-E18-37).
    <div className="flex items-baseline justify-between gap-4">
      <h2 id={headingId} className="m-0 type-h2 break-words text-ink-heading">
        {heading}
      </h2>
      {linkTo !== undefined && linkWords !== undefined && (
        <Link to={linkTo} className="min-w-0 text-right font-semibold text-link underline">
          {linkWords}
        </Link>
      )}
    </div>
  );
}
