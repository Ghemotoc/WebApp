/**
 * ReaderStoryPageSide: "On the story page", the right column of "What readers see" (NEWLOOK-8b,
 * board E33).
 *
 * A white box, as board E33 draws it: the heading, "Under Shared by the writer, readers get:",
 * then one bordered card per area that is on, each with its line icon, its name and a count
 * ("9 characters · Ilie kept private", "11 relationships", "11 entries"), and a note on the
 * chapter guard at the end. With no area on, one plain line says the story page shows nothing
 * from the plan. The counts follow the switches live, because they read the same answers the
 * page's switches and rows read.
 * Who uses it: ReaderViewPage (as AtlasFrame's aside). What it calls: useStoryCast (the
 * characters and which are kept private), useAtlasSectionCounts (relationships and entries) and
 * ActionIcon.
 */
import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';

import { planAreas, type PlanArea } from '../api/publicPlan';
import type { PlanVisibility } from '../api/readerView';
import { useAtlasSectionCounts } from '../hooks/useAtlasSectionCounts';
import { useStoryCast } from '../hooks/useStoryCast';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** The line icon beside each area's name. */
const areaIcons: Record<PlanArea, ActionIconName> = {
  characters: 'people',
  relationship_map: 'map',
  family_tree: 'link',
  bible: 'openBook',
  timeline: 'clock',
};

/** What the column needs. */
export interface ReaderStoryPageSideProps {
  slug: string;
  visibility: PlanVisibility;
}

/**
 * The characters' count line: how many readers get, and who is kept private.
 *
 * @returns "9 characters · Ilie Pavel kept private", or an empty string while the cast loads
 */
function useCharactersLine(slug: string, visibility: PlanVisibility): string {
  const { t } = useAtlasTranslation();
  const { cast } = useStoryCast(slug);
  if (!cast) return '';
  // Step 1: split the cast into the characters readers get and the ones kept private.
  const keptPrivate = cast.characters.filter(
    (character) => visibility.items[character.id]?.isPrivate === true,
  );
  const shownCount = cast.characters.length - keptPrivate.length;
  const shownText = t('readers.side.characters', { count: shownCount });
  // Step 2: name the one kept private, or count them when there are more.
  const firstPrivate = keptPrivate[0];
  if (firstPrivate === undefined) return shownText;
  const privateText =
    keptPrivate.length === 1
      ? t('readers.side.keptPrivateNamed', { name: firstPrivate.name })
      : t('readers.side.keptPrivate', { count: keptPrivate.length });
  return `${shownText} · ${privateText}`;
}

/**
 * Every area's count line; the family tree and the timeline have none (the counts don't hold
 * them, and board E33 draws neither).
 */
function useAreaLines(slug: string, visibility: PlanVisibility): Record<PlanArea, string> {
  const { t } = useAtlasTranslation();
  const counts = useAtlasSectionCounts(slug);
  const charactersLine = useCharactersLine(slug, visibility);
  return {
    characters: charactersLine,
    relationship_map:
      counts === undefined ? '' : t('readers.side.relationships', { count: counts.relationships }),
    family_tree: '',
    bible: counts === undefined ? '' : t('readers.side.entries', { count: counts.world }),
    timeline: '',
  };
}

/** One area's card: its icon, its name and its count line. */
function AreaCard({ area, line }: { area: PlanArea; line: string }) {
  const { t } = useAtlasTranslation();
  return (
    <li className="flex items-center gap-3 rounded-field border border-border px-3 py-3">
      <ActionIcon name={areaIcons[area]} size={18} className="shrink-0 text-ink-heading" />
      <div className="flex min-w-0 flex-col">
        <span className="type-label font-semibold text-ink-heading">
          {t(`readers.areas.names.${area}`)}
        </span>
        {line !== '' && <span className="type-meta text-ink-muted">{line}</span>}
      </div>
    </li>
  );
}

/**
 * Renders the column.
 *
 * @returns the white box with a card per area that is on
 */
export function ReaderStoryPageSide({ slug, visibility }: ReaderStoryPageSideProps) {
  const { t } = useAtlasTranslation();
  const lines = useAreaLines(slug, visibility);
  // The cards follow the switches' order, whatever order the answer lists them in.
  const areasOn = planAreas.filter((area) => visibility.areas.includes(area));
  return (
    <section
      aria-labelledby="atlas-reader-side-heading"
      className="flex flex-col gap-3 rounded-card border border-border bg-editor-paper p-6"
    >
      <h2 id="atlas-reader-side-heading" className="m-0 type-subheading text-ink-heading">
        {t('readers.side.heading')}
      </h2>
      {areasOn.length === 0 && (
        <p className="m-0 type-meta text-ink-muted">{t('readers.side.none')}</p>
      )}
      {areasOn.length > 0 && (
        <>
          <p className="m-0 -mt-2 type-meta text-ink-muted">{t('readers.side.lead')}</p>
          <ul
            aria-label={t('readers.side.listLabel')}
            className="m-0 flex list-none flex-col gap-2 p-0"
          >
            {areasOn.map((area) => (
              <AreaCard key={area} area={area} line={lines[area]} />
            ))}
          </ul>
          <p className="m-0 type-meta text-ink-muted">{t('readers.side.note')}</p>
        </>
      )}
    </section>
  );
}
