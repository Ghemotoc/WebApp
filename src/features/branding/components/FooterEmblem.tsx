/**
 * FooterEmblem: the cat alone, in the footer's white (S1-E20-24; Robert, 1 Jan 2027: "I think here
 * in the footer where we have the Ghemotoc spelled out like that, we should only have the emblem,
 * not the name").
 *
 * The footer's band is dark by day and at night, so it takes the night emblem in both themes. The
 * bundled cat is a CSS mask filled with --on-footer, because BrandMark's --logo is ink by day and
 * would not show on the band. An emblem staff uploaded keeps its own colours. It is decorative: the
 * link around it carries the name for a screen reader. 32 px tall, as in the top bar.
 * Who shows it: Footer. What it calls: useBrandAssets().
 */
import { useBrandAssets } from '../hooks/useBrandAssets';
import { defaultBrandPicture } from '../lib/brandDefaults';

/**
 * Renders the emblem.
 *
 * @returns the white cat, or the uploaded night emblem
 */
export function FooterEmblem() {
  const { emblem_dark: nightEmblem } = useBrandAssets();
  // The hook lays an uploaded picture over the bundled cat, so this is never empty today.
  if (nightEmblem === null) return null;
  // An uploaded emblem is a picture with its own colours.
  if (nightEmblem !== defaultBrandPicture.emblem_dark) {
    return (
      <img
        src={nightEmblem}
        alt=""
        aria-hidden="true"
        data-brand-emblem="footer"
        className="h-8 w-auto"
      />
    );
  }
  // The box has the drawing's own shape (1000 by 1093), so its left edge is the cat's left edge.
  return (
    <span
      aria-hidden="true"
      data-brand-emblem="footer"
      className="inline-block aspect-[1000/1093] h-8 shrink-0 bg-on-footer"
      style={{
        maskImage: `url(${nightEmblem})`,
        WebkitMaskImage: `url(${nightEmblem})`,
        maskSize: '100% 100%',
        WebkitMaskSize: '100% 100%',
      }}
    />
  );
}
