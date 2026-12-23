/**
 * OfferClosingLine: the early-member offer line above the last Join free of a page, for visitors
 * ("Join by 31 January 2027: Pro free for 12 months once plans open."; LANDING-FIX-1a, boards A02,
 * A10d and A10f, Robert approved 14 Dec 2026, 09:15 UTC).
 *
 * It shows the same staff-written line as the offer banner, so it ends on the same day and staff
 * change it in one place (Staff › Website › Offer banner). Members never see it.
 * Who shows it: the home page's Start in 3 steps (LandingSteps) and a landing page's call to
 * action marked offer_line (BuilderBlocks). What it calls: useVisitorOfferLine.
 */
import { useVisitorOfferLine } from '../hooks/useVisitorOfferLine';

/**
 * Renders the line, or nothing.
 *
 * @param props.language - the language of the copy around it
 * @param props.className - where it sits (centred under steps, or left in a box)
 * @returns the line, or nothing for a member or when no offer is live
 */
export function OfferClosingLine({
  language,
  className = '',
}: {
  language: string;
  className?: string;
}) {
  const words = useVisitorOfferLine(language);
  if (words === null) return null;
  return <p className={`m-0 type-label font-semibold text-ink-heading ${className}`}>{words}</p>;
}
