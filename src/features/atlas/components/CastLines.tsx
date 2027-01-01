/**
 * CastLines: the lines of the relationship map (story S1-E17-39).
 *
 * At rest each two people share one thin grey line, whatever number of relationships they have.
 * When somebody stands out, their lines take the color and the dashes of each kind, side by side
 * when there is more than one, and the other lines fade. It is drawing only, hidden from screen
 * readers: the list under the map says every relationship in words.
 * Who uses it: CastDrawing. What it calls: lineStyleOf.
 */
import type { CastHighlight } from '../lib/castFocus';
import type { MapLine } from '../lib/castMap';
import type { MapPoint } from '../lib/castLayoutGeometry';
import { lineStyleOf, type RelationshipColours } from '../lib/relationshipCategories';

import type { PlacedCastMap } from '../hooks/useCastLayout';

/** The room between two lines of the same two people, in pixels. */
const sideBySide = 6;

/** What the lines need. */
export interface CastLinesProps {
  map: PlacedCastMap;
  /** What stands out, or null at rest. */
  highlight: CastHighlight | null;
  /** The colors the writer picked for the categories. */
  colours: RelationshipColours;
}

/** The ends of the line at `index` of `count` lines side by side between two people. */
function shiftedEnds(from: MapPoint, to: MapPoint, index: number, count: number) {
  const length = Math.hypot(to.x - from.x, to.y - from.y) || 1;
  const shift = (index - (count - 1) / 2) * sideBySide;
  // The side direction, at right angles to the line.
  const across = (-(to.y - from.y) / length) * shift;
  const down = ((to.x - from.x) / length) * shift;
  return { x1: from.x + across, y1: from.y + down, x2: to.x + across, y2: to.y + down };
}

/** The colored lines between two people, one for each kind that stands out. */
function ColoredLines({
  line,
  ends,
  categories,
  colours,
}: {
  line: MapLine;
  ends: [MapPoint, MapPoint];
  categories: MapLine['categories'];
  colours: RelationshipColours;
}) {
  return categories.map((category, index) => {
    const style = lineStyleOf(category, colours);
    return (
      <line
        key={category}
        data-map-line={line.ids.join(' ')}
        data-category={category}
        {...shiftedEnds(...ends, index, categories.length)}
        stroke={style.colour}
        strokeWidth={style.width}
        strokeDasharray={style.dashes}
        strokeLinecap="round"
      />
    );
  });
}

/**
 * Renders the lines.
 *
 * @returns the SVG under the faces
 */
export function CastLines({ map, highlight, colours }: CastLinesProps) {
  return (
    <svg
      aria-hidden="true"
      width={map.width}
      height={map.height}
      className="pointer-events-none absolute inset-0"
    >
      {map.lines.map((line, index) => {
        const from = map.places[line.pair[0]] as MapPoint;
        const to = map.places[line.pair[1]] as MapPoint;
        const categories = highlight?.lines.get(index);
        const key = line.ids.join(' ');
        if (categories !== undefined) {
          return (
            <ColoredLines
              key={key}
              line={line}
              ends={[from, to]}
              categories={categories}
              colours={colours}
            />
          );
        }
        return (
          <line
            key={key}
            data-map-line={key}
            {...shiftedEnds(from, to, 0, 1)}
            className={`cast-map-line ${highlight === null ? '' : 'is-faded'}`}
          />
        );
      })}
    </svg>
  );
}
