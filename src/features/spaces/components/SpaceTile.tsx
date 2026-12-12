/**
 * SpaceTile: the 64 px square that starts each row on the Spaces page (CALM-9, board F06, 23 Nov
 * 2026): the space's logo once its check passed (CLAUDE.md rule 19), or its banner colour as a
 * blob when it has none. Never initials or a face (board F06).
 *
 * The small size is the 40 px tile of Together's Spaces box (board F01, kit .spt.s; NEWLOOK-9b),
 * with the 12 px field corner and a faint edge so a pale colour still shows on the page.
 * The space's name sits right beside it, so the tile is decoration for screen readers.
 * Who shows it: SpaceRow, and SpacesCard on Together (small). What it calls: useSpaceLogoView (the logo's signed address) and
 * lib/spaceLook.ts's bannerSwatch (the colour).
 */
import type { Space } from '../api/spaces';
import { useSpaceLogoView } from '../hooks/useSpaceLogo';
import { bannerSwatch } from '../lib/spaceLook';

/** The two sizes: 64 px on the Spaces page, 40 px in Together's side column. */
const sizeClasses = {
  large: 'size-16 rounded-card',
  small: 'size-10 rounded-field border border-hairline',
} as const;

/**
 * Renders the tile.
 *
 * @param props.space - the space
 * @param props.size - large (64 px, the default) or small (40 px)
 * @returns the logo, or the colour blob
 */
export function SpaceTile({
  space,
  size = 'large',
}: {
  space: Space;
  size?: keyof typeof sizeClasses;
}) {
  const view = useSpaceLogoView(space).data ?? null;
  // A logo shows only once it passed its check; until then (or without one) the colour shows.
  const logoUrl = view !== null && view.state === 'visible' ? view.url : null;
  if (logoUrl !== null) {
    return (
      <img
        src={logoUrl}
        alt=""
        data-testid="space-logo"
        className={`${sizeClasses[size]} flex-none border border-border bg-surface-solid object-cover`}
      />
    );
  }
  return (
    <span
      aria-hidden="true"
      data-testid="space-tile-colour"
      className={`${sizeClasses[size]} flex-none`}
      style={{ background: bannerSwatch(space.banner) }}
    />
  );
}
