/**
 * CastList: a story's characters on the Characters page, with the filter above them (user stories
 * bundle 6, stories 6.3 and 6.4; boards E22 and E23, redrawn in NEWLOOK-8a).
 *
 * "Filter characters" (a search field whose example says what it matches), how many characters
 * there are, then the characters in role order (Protagonist, Deuteragonist, Antagonist,
 * Supporting, Minor, Mentioned only), each role a small heading over its rows. A row is the 40 px
 * face (initials until a drawn picture passes the check), the name and the character in a line;
 * the whole row opens the sheet, while the link's name stays the character's name. The filter
 * narrows the rows as the writer types, by name or "also known as", without minding accents;
 * nothing found says "No one matches “…”". The open character's row carries aria-current and
 * sits on the lilac tint with a 2 px ink edge, so it isn't told by colour alone. In a book of a
 * series each row ends with "From the series" or "This book only" (PREMIUM-2b, board E42).
 * Who uses it: CharactersPage. What it calls: lib/castGroups.ts, SearchInput, CharacterFace and
 * SeriesItemLabel.
 */
import { Link } from 'react-router';

import { SearchInput } from '@/components/ui/SearchInput';
import { cn } from '@/lib/utils';

import type { StoryCharacter } from '../api/characters';
import { groupCast, type CastGroup } from '../lib/castGroups';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterFace } from './CharacterFace';
import { SeriesItemLabel } from './SeriesItemLabel';

/** What the list needs. */
export interface CastListProps {
  slug: string;
  characters: StoryCharacter[];
  /** What the writer typed in the filter box. */
  filter: string;
  onFilterChange: (filter: string) => void;
  /** The character whose sheet is open, if any. */
  openCharacterId: string | undefined;
  /** True for a book in a series: each row says "From the series" or "This book only", and the
   * count moves to the line under the series filter (PREMIUM-2b, board E42). */
  showsSeriesLabels?: boolean;
}

/** One character's row: the face, the name as a link over the whole row, and the line. */
function CastRow({
  slug,
  character,
  isOpen,
  showsSeriesLabel,
}: {
  slug: string;
  character: StoryCharacter;
  isOpen: boolean;
  showsSeriesLabel: boolean;
}) {
  const summary = character.sheet.summary ?? '';
  return (
    <li
      className={cn(
        'relative flex items-center gap-3 rounded-field px-3 py-2 hover:bg-hero',
        isOpen && 'bg-hero ring-2 ring-chip-on ring-inset',
      )}
    >
      <CharacterFace id={character.id} name={character.name} character={character} size="medium" />
      <div className="flex min-w-0 flex-1 flex-col">
        {/* The link stretches over the row, so a click anywhere opens the sheet. */}
        <Link
          to={`/plan/s/${slug}/characters/${character.id}`}
          aria-current={isOpen ? 'page' : undefined}
          className="type-label font-semibold wrap-anywhere text-ink-heading no-underline after:absolute after:inset-0 after:rounded-field"
        >
          {character.name}
        </Link>
        {summary !== '' && <p className="m-0 type-meta wrap-anywhere">{summary}</p>}
      </div>
      {showsSeriesLabel && (
        <div className="relative self-center">
          <SeriesItemLabel fromSeries={character.fromSeries} />
        </div>
      )}
    </li>
  );
}

/** One role: its small heading, then its rows. */
function RoleGroup({
  slug,
  group,
  openCharacterId,
  showsSeriesLabels,
}: {
  slug: string;
  group: CastGroup;
  openCharacterId: string | undefined;
  showsSeriesLabels: boolean;
}) {
  const { t } = useAtlasTranslation();
  return (
    <li className="flex flex-col gap-1 not-first:pt-3">
      <p className="m-0 eyebrow px-3">{t(`characters.role.${group.role}`)}</p>
      <ul className="m-0 flex list-none flex-col p-0">
        {group.characters.map((character) => (
          <CastRow
            key={character.id}
            slug={slug}
            character={character}
            isOpen={character.id === openCharacterId}
            showsSeriesLabel={showsSeriesLabels}
          />
        ))}
      </ul>
    </li>
  );
}

/**
 * Renders the filter and the rows.
 *
 * @returns the filter, the count and the rows, or the line for no characters or no match
 */
export function CastList({
  slug,
  characters,
  filter,
  onFilterChange,
  openCharacterId,
  showsSeriesLabels = false,
}: CastListProps) {
  const { t } = useAtlasTranslation();
  // Step 1: a story with no characters yet says how to add the first.
  if (characters.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{t('characters.none')}</p>;
  }
  // Step 2: role order, then name order inside each role (lib/castGroups.ts), narrowed by the
  // filter.
  const groups = groupCast(characters, filter);
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <SearchInput
        id="atlas-cast-filter"
        label={t('characters.filter')}
        placeholder={t('characters.filterHint')}
        isCompact
        isLabelShown
        value={filter}
        onChange={(event) => onFilterChange(event.target.value)}
      />
      {!showsSeriesLabels && (
        <p className="m-0 type-meta">{t('characters.count', { count: characters.length })}</p>
      )}
      {groups.length === 0 ? (
        <p className="m-0 type-body text-ink-muted">
          {t('characters.noMatch', { filter: filter.trim() })}
        </p>
      ) : (
        <ul aria-label={t('characters.heading')} className="m-0 flex list-none flex-col p-0">
          {groups.map((group) => (
            <RoleGroup
              key={group.role}
              slug={slug}
              group={group}
              openCharacterId={openCharacterId}
              showsSeriesLabels={showsSeriesLabels}
            />
          ))}
        </ul>
      )}
    </div>
  );
}
