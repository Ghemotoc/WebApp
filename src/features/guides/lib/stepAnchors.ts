/**
 * The places on a guide's page that its contents link to, and a step's words there (S1-E11-123).
 *
 * Who calls it: GuideSteps and GuideTryIt (which carry the ids), GuideContents and
 * GuideContentsBar (which link to them) and useStepInView (which watches them).
 */
import { withBrand } from '@/features/website/lib/brandText';

/** The id of the exercise's heading. */
export const challengeAnchor = 'guide-try-it';

/**
 * A step's id on the page.
 *
 * @param number - the step's number, from 1
 * @returns "step-1", "step-2" and so on
 */
export function stepAnchor(number: number): string {
  return `step-${number}`;
}

/**
 * A step's heading as the contents write it: without its closing full stop (board A13).
 *
 * @param heading - the step's heading
 * @returns the words, with the product's name filled in
 */
export function contentsLabel(heading: string): string {
  return withBrand(heading.trim().replace(/[.。]$/u, ''));
}
