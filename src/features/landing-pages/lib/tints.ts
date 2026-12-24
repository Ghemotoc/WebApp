/**
 * tints: the background class of each tint a product page's band may take (S1-E11-92). Written out
 * in full, because Tailwind only finds whole class names.
 * Who calls it: ToolHero, RenameCastBlock and ClosingBlock. What it calls: nothing.
 */
import type { LandingTint } from '@/schemas/landingPages';

/** Every tint's class; the values are the card tokens in src/styles/tokens.css. */
const tintClasses: Record<LandingTint, string> = {
  lilac: 'bg-card-lilac',
  sky: 'bg-card-sky',
  yellow: 'bg-card-yellow',
  pink: 'bg-card-pink',
  green: 'bg-card-green',
};

/**
 * The class for a block's tint.
 *
 * @param tint - the tint staff picked, or undefined
 * @returns the class; lilac when none was picked
 */
export function tintClassOf(tint: LandingTint | undefined): string {
  return tintClasses[tint ?? 'lilac'];
}
