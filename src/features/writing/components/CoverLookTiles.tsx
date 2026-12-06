/**
 * CoverLookTiles: the cover's five looks as board D07 draws them in Story settings › Cover
 * (NEWLOOK-7a; kit `.looktile`): Label, Big title, Initial, Picture and Custom, each a 2:3
 * cover in a bordered tile with its name under it; the picked one has the Revolver edge.
 *
 * Which looks fit which saved cover is the database's rule (stories_cover_style_fits_kind): a
 * drawn background takes Label, Big title or Initial; an uploaded picture takes Picture or
 * Custom; the automatic cover is always a Label. A tile that doesn't fit the saved cover stays in
 * view but is aria-disabled, and the line under the tiles says what it needs, so the five looks
 * always show (as drawn) and nothing is picked that the database would refuse.
 * The tiles are buttons with aria-pressed: a screen reader hears "Big title, toggle button,
 * pressed". Picking one saves at once (CoverLookPicker's useCoverLook).
 * Who uses it: CoverLookPicker. What it calls: DrawnCover, ActionIcon.
 */
import { useTranslation } from 'react-i18next';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { ActionIcon } from '@/components/icons/ActionIcon';
import { cn } from '@/lib/utils';

import type { CoverStyleValue } from '../api/stories';

/** The five looks in the board's order. */
const lookOrder: CoverStyleValue[] = ['label', 'big_title', 'initial', 'picture', 'custom'];

/** The looks drawn from an uploaded picture; the tile shows a picture sign instead of a cover. */
const pictureLooks: CoverStyleValue[] = ['picture', 'custom'];

/** What the tiles need. */
export interface CoverLookTilesProps {
  title: string;
  /** The saved cover's colours and font, drawn in each look. */
  choice: DrawnCoverChoice;
  /** The look the story has now. */
  current: CoverStyleValue;
  /** The looks the saved cover can take. */
  fitting: CoverStyleValue[];
  onPick: (style: CoverStyleValue) => void;
}

/**
 * One tile's cover: the story's colours in that look, or a picture sign for the upload looks.
 *
 * @returns the 2:3 drawing
 */
function TileCover({
  style,
  title,
  choice,
}: {
  style: CoverStyleValue;
  title: string;
  choice: DrawnCoverChoice;
}) {
  if (pictureLooks.includes(style)) {
    return (
      <span className="flex aspect-[2/3] w-16 items-center justify-center rounded-cover border border-hairline bg-tint text-ink-muted">
        <ActionIcon name="picture" size={20} />
      </span>
    );
  }
  // The drawn looks only take Label, Big title or Initial (DrawnCoverChoice['style']).
  const drawnStyle = style === 'big_title' || style === 'initial' ? style : 'label';
  return (
    <DrawnCover
      title={title}
      choice={{ ...choice, style: drawnStyle }}
      size="tile"
      isDecorative
      className="w-16"
    />
  );
}

/**
 * Renders the five tiles in one row (two lines on a narrow screen).
 *
 * @returns the list of tiles
 */
export function CoverLookTiles({ title, choice, current, fitting, onPick }: CoverLookTilesProps) {
  const { t } = useTranslation('writing');
  return (
    <ul className="m-0 grid list-none grid-cols-3 gap-3 p-0 min-[640px]:grid-cols-5">
      {lookOrder.map((style) => {
        const fits = fitting.includes(style);
        const isPicked = style === current;
        return (
          <li key={style}>
            <button
              type="button"
              aria-pressed={isPicked}
              aria-disabled={fits ? undefined : true}
              onClick={() => {
                // Step 1: a look that doesn't fit the saved cover does nothing; the line says why.
                if (fits && !isPicked) onPick(style);
              }}
              className={cn(
                'flex w-full flex-col items-center gap-2 rounded-field border bg-field px-2 pt-2 pb-2',
                isPicked ? 'border-2 border-ink-heading' : 'border-control-border',
                fits ? 'cursor-pointer hover:bg-tint' : 'cursor-not-allowed opacity-60',
              )}
            >
              <TileCover style={style} title={title} choice={choice} />
              <span className="type-meta font-semibold text-ink-heading">
                {t(`cover.look.styles.${style}`)}
              </span>
            </button>
          </li>
        );
      })}
    </ul>
  );
}
