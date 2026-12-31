/**
 * LineSample: a short piece of a category's line, in its color and dashes, so a kind chip and a
 * sentence on the card say which line they are about (story S1-E17-39).
 *
 * It is drawing only: the category's name or the sentence always stands beside it.
 * Who uses it: KindChips and CastCard. What it calls: lineStyleOf.
 */
import {
  lineStyleOf,
  type RelationshipCategory,
  type RelationshipColours,
} from '../lib/relationshipCategories';

/** The sample's size in pixels: long enough for two dashes of the longest pattern. */
const sampleWidth = 28;
const sampleHeight = 4;

/**
 * Draws the sample.
 *
 * @param props.category - the category
 * @param props.colours - the writer's picks
 * @returns a small line, hidden from screen readers
 */
export function LineSample({
  category,
  colours,
}: {
  category: RelationshipCategory;
  colours: RelationshipColours;
}) {
  const { colour, dashes, width } = lineStyleOf(category, colours);
  return (
    <svg
      aria-hidden="true"
      data-line-sample={category}
      width={sampleWidth}
      height={sampleHeight}
      className="shrink-0"
    >
      <line
        x1={2}
        x2={sampleWidth - 2}
        y1={sampleHeight / 2}
        y2={sampleHeight / 2}
        stroke={colour}
        strokeWidth={width}
        strokeDasharray={dashes}
        strokeLinecap="round"
      />
    </svg>
  );
}
