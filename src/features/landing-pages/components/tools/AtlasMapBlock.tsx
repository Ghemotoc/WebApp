/**
 * AtlasMapBlock: "Keep track of every character" (S1-E11-93; Anna's drawing of 23 Dec 2026): a
 * tinted band with the words and a link, and under them Story Atlas with a sample story: its
 * areas with how many things each holds, and the working relationship map.
 *
 * The areas are a plain list, not a menu: only the map is shown here, and the Story Atlas page
 * shows the rest. The map's code and Story Atlas's texts load once the band nears the screen; a
 * box of about the same height holds the place until then.
 * Who shows it: ToolBlockView. What it calls: AtlasMapSample (lazy), parseAtlasAreas and tintClassOf.
 */
import { lazy, Suspense, useId, useRef } from 'react';
import { Link } from 'react-router';

import { ArrowRightIcon } from '@/components/icons/ArrowRightIcon';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { useIsNear } from '@/lib/use-is-near';
import { cn } from '@/lib/utils';
import { safeLandingLink, type LandingBlock, type LandingLanguage } from '@/schemas/landingPages';

import { parseAtlasAreas, type AtlasArea } from '../../lib/atlasSample';
import { wordsOf } from '../../lib/blocks';
import { tintClassOf } from '../../lib/tints';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

/** The real map, in a chunk of its own with Story Atlas's texts. */
const AtlasMapSample = lazy(() => import('./AtlasMapSample'));

/** How near the screen the band must come before the map downloads: about one screen. */
const MAP_LOAD_MARGIN = '800px';

/** The place in the list of the area the block shows open. */
const OPEN_AREA = 1;

/** Holds the map's place while it loads. */
const placeHolder = <div className="min-h-[600px] rounded-card sm:min-h-[560px]" />;

/**
 * The Atlas's areas: a column beside the map from 1024 px, a line that scrolls under it.
 *
 * @param props.areas - the areas from the CMS
 * @returns the list; the open one is filled and in bold
 */
function AreaList({ areas }: { areas: readonly AtlasArea[] }) {
  const { t } = useLandingPageTranslation();
  return (
    // Focusable, so the keyboard can scroll the line on a narrow screen (WCAG 2.1.1).
    <div
      role="region"
      aria-label={t('atlasAreas')}
      tabIndex={0}
      className="min-w-0 overflow-x-auto rounded-field"
    >
      <ul className="m-0 flex list-none gap-1 p-0 lg:flex-col">
        {areas.map((area, place) => (
          <li
            key={area.name}
            className={cn(
              'flex min-h-11 shrink-0 items-center justify-between gap-3 rounded-field px-3 type-label whitespace-nowrap',
              place === OPEN_AREA
                ? 'bg-chip-on font-semibold text-chip-on-text'
                : 'font-normal text-ink',
            )}
          >
            {area.name}
            <span
              className={cn(
                'type-meta',
                place === OPEN_AREA ? 'text-chip-on-text' : 'text-ink-muted',
              )}
            >
              {area.count}
            </span>
          </li>
        ))}
      </ul>
    </div>
  );
}

/**
 * Renders the band.
 *
 * @returns the section
 */
export function AtlasMapBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const headingId = useId();
  const linkTo = useWebsiteLink();
  const box = useRef<HTMLDivElement>(null);
  const isNear = useIsNear(box, MAP_LOAD_MARGIN);
  const areas = parseAtlasAreas(wordsOf(block, language, 'areas'));
  const body = wordsOf(block, language, 'body');
  return (
    <section
      aria-labelledby={headingId}
      className={`flex flex-col gap-10 rounded-card px-3 pt-8 pb-3 sm:p-10 ${tintClassOf(block.tint)}`}
    >
      {/* Step 1: the words and the link to the Story Atlas page. */}
      <div className="flex flex-col items-start gap-4 px-2 sm:px-0 lg:px-6 lg:pt-6">
        <h2
          id={headingId}
          className="m-0 type-h2 text-balance text-ink-heading sm:type-title lg:type-display"
        >
          {wordsOf(block, language, 'heading')}
        </h2>
        {body !== '' && <p className="m-0 type-lead text-ink">{body}</p>}
        <Link
          to={linkTo(safeLandingLink(block.link))}
          className="inline-flex min-h-6 items-center gap-2 type-label font-semibold text-link underline underline-offset-4"
        >
          {wordsOf(block, language, 'link_label')}
          <ArrowRightIcon />
        </Link>
      </div>
      {/* Step 2: the Atlas itself: its areas, then the open one with its map. */}
      <div
        ref={box}
        className="grid min-w-0 gap-4 rounded-card bg-paper p-3 sm:p-4 lg:grid-cols-[180px_minmax(0,1fr)]"
      >
        <AreaList areas={areas} />
        <div className="flex min-w-0 flex-col gap-4">
          <h3 className="m-0 type-h2 text-ink-heading">{areas[OPEN_AREA]?.name}</h3>
          {isNear ? (
            <Suspense fallback={placeHolder}>
              <AtlasMapSample
                sampleKey={block.id}
                people={wordsOf(block, language, 'people')}
                ties={wordsOf(block, language, 'ties')}
              />
            </Suspense>
          ) : (
            placeHolder
          )}
        </div>
      </div>
    </section>
  );
}
