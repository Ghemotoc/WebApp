/**
 * AtlasCardPicture: the small drawing at the top of a Story Atlas card on the story page (S1-E20-13,
 * board R8-StoryPage).
 *
 * Characters: the first letters of the first three in white circles, and "+6". Every other part: its
 * own icon in one circle, the same as in the reader's Contents (lib/sharedAreaIcons.ts).
 * For the eye only: TintCard hides it from a screen reader, and the card's line says the names.
 * Who uses it: StoryWorldLinks. What it calls: namesInArea and initialsOf.
 */
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import type { PlanArea, PublicPlan } from '@/features/atlas/api/publicPlan';
import { initialsOf } from '@/features/people/lib/formatting';

import { namesInArea, NAMES_ON_A_CARD } from '../lib/atlasCardNames';
import { sharedAreaIcons } from '../lib/sharedAreaIcons';

/** A white circle, 40 px. */
const CIRCLE =
  'inline-flex size-10 flex-none items-center justify-center rounded-full bg-paper type-meta font-semibold text-ink';

/**
 * The first characters as circles, and how many more there are.
 *
 * @returns the row of circles
 */
function CharacterCircles({ names }: { names: string[] }) {
  const { i18n } = useTranslation();
  const isShort = names.length <= NAMES_ON_A_CARD + 1;
  const shown = isShort ? names : names.slice(0, NAMES_ON_A_CARD);
  const more = names.length - shown.length;
  return (
    <div className="flex items-center gap-1">
      {shown.map((name, index) => (
        <span key={`${index}-${name}`} className={CIRCLE}>
          {initialsOf(name)}
        </span>
      ))}
      {more > 0 && (
        <span className="ps-1 type-meta font-semibold text-on-card">
          {`+${new Intl.NumberFormat(i18n.language).format(more)}`}
        </span>
      )}
    </div>
  );
}

/**
 * Renders the drawing.
 *
 * @param props.plan - the public plan
 * @param props.area - the part the card opens
 * @returns the drawing, 40 px tall, so the titles of a row stand in one line
 */
export function AtlasCardPicture({ plan, area }: { plan: PublicPlan; area: PlanArea }) {
  const names = namesInArea(plan, area);
  if (area === 'characters' && names.length > 0) return <CharacterCircles names={names} />;
  return (
    <span className={CIRCLE}>
      <ActionIcon name={sharedAreaIcons[area]} size={20} />
    </span>
  );
}
