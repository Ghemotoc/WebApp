/**
 * CharactersPage: /plan/s/:storySlug/characters and …/characters/:characterId, a story's cast in
 * Story Atlas (stories S1-E17-08 to S1-E17-11 and S1-E17-13; user stories bundle 6, stories 6.3
 * and 6.4, boards E22 and E23).
 *
 * The Story Atlas top bar, then "Characters" with "New character" under it (the page's one main
 * button; its words fold to the icon after 3 visits, story 6.3) and the private note. Then the
 * list (CastList) on the left and, on the right, the open character's sheet or "Choose a character
 * to open their sheet.". On a phone the list stands alone, and an open sheet is its own page with
 * "Characters" to go back; from 1024 px the list stays beside an open sheet (story 6.4), from
 * 768 px beside the empty place (story 6.3). "New character" adds "New character" at the end and
 * opens its sheet. Only the writer sees any of it.
 * For a book in a series (PREMIUM-2b, board E42): "Add from the series" beside New character, the
 * filter (Everyone in this book, From the series, This book only) with the line that counts both
 * kinds, and a label on every row.
 * Who calls it: src/app/router.tsx (loaded only when a writer opens it). What it calls:
 * useStoryCast → story_cast() and the character functions; useMyStories for the top bar;
 * SeriesListTools and AddFromSeriesDialog for the series.
 */
import { useState } from 'react';
import { Link, useLocation, useNavigate, useParams } from 'react-router';

import { NavIcon } from '@/components/icons/NavIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';

import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { StoryCast } from '../api/characters';
import { isNewItemState, newItemState, useFocusNewItem } from '../hooks/useFocusNewItem';
import { useStoryCast } from '../hooks/useStoryCast';
import { countAtlasVisit, showsAddHints } from '../lib/addHintVisits';
import { filterBySeries, type SeriesFilter } from '../lib/seriesFilter';
import { writeAddressFor } from '../lib/writeAddress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AddFromSeriesButton } from './AddFromSeriesDialog';
import { AtlasLearnLink } from './AtlasLearnLink';
import { AtlasPageHeading } from './AtlasPageHeading';
import { AtlasEmptyBox } from './AtlasEmptyBox';
import { AtlasFrame } from './AtlasFrame';
import { CastList } from './CastList';
import { CharacterSheet } from './CharacterSheet';
import { NewCharacterButton } from './NewCharacterButton';
import { SeriesListNote, SeriesListTools } from './SeriesListTools';

/** The open character's sheet, or a plain line when the address names no character. */
function OpenCharacter({
  slug,
  cast,
  characterId,
}: {
  slug: string;
  cast: StoryCast;
  characterId: string;
}) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const changers = useStoryCast(slug);
  const character = cast.characters.find((candidate) => candidate.id === characterId);
  const { state } = useLocation();
  useFocusNewItem('atlas-character-name', character !== undefined && isNewItemState(state));

  // Step 1: an address for a character that no longer exists (deleted, or a typo).
  if (character === undefined)
    return <p className="m-0 text-ink-muted">{t('characters.notFound')}</p>;

  // Step 2: the sheet, saving each change as the writer makes it.
  return (
    <CharacterSheet
      key={character.id}
      slug={slug}
      cast={cast}
      character={character}
      saveChange={async (change) => changers.save(character.id, change)}
      uploadPicture={async (file) => changers.uploadPicture(character.id, file)}
      removePicture={async () => changers.removePicture(character.id)}
      onDelete={async () => {
        await changers.remove(character.id);
        await navigate(`/plan/s/${slug}/characters`);
      }}
    />
  );
}

/**
 * The dashed box while no character is open (board E22): beside the list it says to choose one, and
 * with nobody in the story yet it stands alone, across the page, and says how to start (S1-E3-23).
 * Both lead to the guide about building a character (S1-E21-04).
 */
function NobodyOpen({ hasCharacters }: { hasCharacters: boolean }) {
  const { t } = useAtlasTranslation();
  return (
    <AtlasEmptyBox
      icon="person"
      title={t(hasCharacters ? 'characters.choose' : 'characters.none')}
      note={t(hasCharacters ? 'characters.chooseNote' : 'characters.noneNote')}
      link={<AtlasLearnLink page="characterGuide" />}
    />
  );
}

/** "Characters", the way back to the list above an open sheet on phones and tablets. */
function BackToCast({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  return (
    <Link
      to={`/plan/s/${slug}/characters`}
      className={`${buttonClassName({ variant: 'text' })} self-start min-[1024px]:hidden`}
    >
      <NavIcon name="back" size={16} />
      {t('characters.backToCast')}
    </Link>
  );
}

/**
 * The list column: the rows the series filter keeps (PREMIUM-2b, board E42). No line counts the
 * cast against a plan (V87, Robert, 12 Dec 2026).
 */
function CastColumn({
  slug,
  cast,
  characterId,
  seriesFilter,
}: {
  slug: string;
  cast: StoryCast;
  characterId: string | undefined;
  seriesFilter: SeriesFilter;
}) {
  const { t } = useAtlasTranslation();
  const [filter, setFilter] = useState('');
  const shown = filterBySeries(cast.characters, seriesFilter);
  return (
    <>
      {shown.length === 0 && cast.characters.length > 0 ? (
        <p className="m-0 type-body text-ink-muted">{t('series.items.noMatch')}</p>
      ) : (
        <CastList
          slug={slug}
          characters={shown}
          filter={filter}
          onFilterChange={setFilter}
          openCharacterId={characterId}
          showsSeriesLabels={cast.series !== null}
        />
      )}
    </>
  );
}

/**
 * The cast: the list on the left and the sheet (or "Choose a character…") on the right, the list
 * 220 px wide from 1024 px and 300 px from 1280 px (kit .charsplit, boards E22 and E23). Under
 * 1024 px with no character open the list stands alone; an open sheet stands alone with
 * "Characters" to go back (stories 6.3 and 6.4).
 */
function CastBody({
  slug,
  cast,
  characterId,
}: {
  slug: string;
  cast: StoryCast;
  characterId: string | undefined;
}) {
  const isOpen = characterId !== undefined;
  const [seriesFilter, setSeriesFilter] = useState<SeriesFilter>('all');
  return (
    <div className="grid items-start gap-6 min-[1024px]:grid-cols-[220px_minmax(0,1fr)] min-[1280px]:grid-cols-[300px_minmax(0,1fr)] min-[1280px]:gap-8">
      {/* A book in a series: the filter and its count line across the page, and its note under the
          list (board E42). */}
      {cast.series !== null && !isOpen && (
        <div className="min-w-0 min-[1024px]:col-span-2">
          <SeriesListTools
            kind="characters"
            seriesName={cast.series.name}
            items={cast.characters}
            filter={seriesFilter}
            onFilterChange={setSeriesFilter}
          />
        </div>
      )}
      <div
        className={
          isOpen
            ? 'hidden min-w-0 min-[1024px]:flex min-[1024px]:flex-col min-[1024px]:gap-4'
            : 'flex min-w-0 flex-col gap-4'
        }
      >
        <CastColumn slug={slug} cast={cast} characterId={characterId} seriesFilter={seriesFilter} />
      </div>
      {isOpen ? (
        <div className="flex min-w-0 flex-col gap-4">
          <BackToCast slug={slug} />
          <OpenCharacter slug={slug} cast={cast} characterId={characterId} />
        </div>
      ) : (
        <div className="hidden min-w-0 min-[1024px]:block">
          <NobodyOpen hasCharacters />
        </div>
      )}
      {cast.series !== null && !isOpen && (
        <div className="min-w-0 min-[1024px]:col-span-2">
          <SeriesListNote kind="characters" seriesName={cast.series.name} />
        </div>
      )}
    </div>
  );
}

/**
 * "New character" under the page's title: the main button, which makes a character named "New
 * character" and opens its sheet. Its words show for the first 3 visits, then fold to the icon
 * (story 6.3; lib/addHintVisits.ts).
 */
function CastNewCharacter({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const changers = useStoryCast(slug);
  const [visits] = useState(countAtlasVisit);

  /** Makes one with the default name and opens its sheet. */
  async function create() {
    const newId = await changers.create(t('characters.newName'));
    await navigate(`/plan/s/${slug}/characters/${newId}`, { state: newItemState });
  }

  return (
    <NewCharacterButton onCreate={create} isMain isCompact={!showsAddHints(visits)} icon="plus" />
  );
}

/** The heading with its buttons, then the list and the open sheet, or the box while there is nobody. */
function LoadedCast({
  slug,
  cast,
  characterId,
}: {
  slug: string;
  cast: StoryCast;
  characterId: string | undefined;
}) {
  const { t } = useAtlasTranslation();
  const hasNobody = cast.characters.length === 0 && characterId === undefined;
  return (
    <>
      <AtlasPageHeading
        title={t('characters.heading')}
        action={
          <>
            <CastNewCharacter slug={slug} />
            {cast.series !== null && <AddFromSeriesButton storySlug={slug} kind="character" />}
          </>
        }
      />
      {hasNobody ? (
        <NobodyOpen hasCharacters={false} />
      ) : (
        <CastBody slug={slug} cast={cast} characterId={characterId} />
      )}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the Characters page, a wait or a plain message
 */
export function CharactersPage() {
  const { t } = useAtlasTranslation();
  const { storySlug = '', characterId } = useParams();
  const { userId, isKnown } = useSession();
  const { cast, loadFailed } = useStoryCast(storySlug);
  const { stories } = useMyStories();
  const story = stories.find((candidate) => candidate.slug === storySlug);

  if (!isKnown) return <PagePlaceholder shape="people" />;
  return (
    <AtlasFrame
      slug={storySlug}
      writeAddress={writeAddressFor(story)}
      section="characters"
      showsChrome={userId !== null}
    >
      <title>
        {cast ? t('characters.documentTitle', { title: cast.storyTitle }) : t('homeDocumentTitle')}
      </title>
      {userId === null && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {cast === null && <Notice tone="error">{t('notFound')}</Notice>}
      {cast !== undefined && cast !== null && (
        <LoadedCast slug={storySlug} cast={cast} characterId={characterId} />
      )}
    </AtlasFrame>
  );
}
