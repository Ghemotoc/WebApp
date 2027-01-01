/**
 * MoodIcon: the icon of each of the twelve moods (MOODS-1; Robert, 17 Dec 2026), from Phosphor since
 * S1-E16-63. Sizes: 14 px in a chip, 20 px in the picker, 24 px beside a mood page's heading.
 * Hidden from screen readers, because the mood's name always sits beside it.
 * Who uses it: MoodPickerField (the writer's twelve chips), MoodTagHint and StoryListHeader (a mood
 * page). What it calls: PhosphorIcon. The apps draw the same icons (npm run apps:theme).
 * A mood added later without a drawing shows none.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { moodDrawings } from './phosphor/moodDrawings';

/** The mood slugs that have a drawing, mapped to their drawing's name. */
const drawingNames: Readonly<Record<string, keyof typeof moodDrawings>> = {
  feel_good: 'moodFeelGood',
  sad: 'moodSad',
  scary: 'moodScary',
  raw: 'moodRaw',
  twisty: 'moodTwisty',
  dark: 'moodDark',
  hopeful: 'moodHopeful',
  cosy: 'moodCosy',
  funny: 'moodFunny',
  romantic: 'moodRomantic',
  tense: 'moodTense',
  nostalgic: 'moodNostalgic',
};

/**
 * Draws one mood's icon, or nothing for a mood with no drawing yet.
 *
 * @param props.moodSlug - the mood's slug (moods.slug)
 * @param props.size - 14 in a chip, 20 in the picker, 24 beside a heading
 * @returns the SVG, hidden from screen readers, or null
 */
export function MoodIcon({ moodSlug, size = 24, ...iconProps }: IconProps & { moodSlug: string }) {
  const name = drawingNames[moodSlug];
  if (name === undefined) return null;
  return <PhosphorIcon drawing={moodDrawings[name]} size={size} {...iconProps} />;
}
