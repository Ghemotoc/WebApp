/**
 * FluffHero: the opening of a page with nothing of the product to show (S1-E20-16, Team up with us;
 * Anna's drawing, approved by Robert, 31 Dec 2026): the shared tinted band with a ball of fluff
 * beside the words. The picture is decoration, so screen readers skip it.
 * Who shows it: LandingHero, for a hero whose product picture is "fluff". What it calls: SideCardHero.
 */
import type { HeroLookProps } from './HeroLooks';
import { SideCardHero } from './SideCardHero';

/**
 * Renders the band with its picture.
 *
 * @returns the header, or null without a hero
 */
export function FluffHero(props: Omit<HeroLookProps, 'partner'>) {
  const picture = (
    <img
      src="/landing/fluff.webp"
      width={400}
      height={400}
      alt=""
      decoding="async"
      className="mx-auto h-auto w-[200px] lg:w-[280px]"
    />
  );
  return <SideCardHero {...props} card={picture} />;
}
