/**
 * CastAtAGlance: "Characters" on the at-a-glance page: the five characters edited last, then
 * "Open characters" (story S1-E17-06; redrawn in NEWLOOK-8a as board E21's right column draws it).
 *
 * A white box with "Edited recently" under the heading. Each row is one link to the sheet: the
 * character's face (picture or initials), the name in bold and the role under it (the kit's
 * .acrow; the one-line summary of G10a left the row with the board).
 * Who uses it: AtAGlance. What it calls: useStoryCast (the cached cast, for the pictures),
 * AtlasFlatSection and CharacterFace.
 */
import { Link } from 'react-router';

import type { RecentCharacter, StoryPlanPage } from '../api/storyPlans';
import { useStoryCast } from '../hooks/useStoryCast';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasFlatSection } from './AtlasFlatSection';
import { CharacterFace } from './CharacterFace';

/** One character's row: the face, the name and the role, the whole row one link (the kit's .acrow). */
function CastRow({
  character,
  address,
  full,
}: {
  character: RecentCharacter;
  address: string;
  full: Parameters<typeof CharacterFace>[0]['character'];
}) {
  const { t } = useAtlasTranslation();
  return (
    <li>
      <Link
        to={address}
        className="flex min-h-11 items-center gap-3 rounded-field px-3 py-2 text-ink no-underline hover:bg-tint"
      >
        <CharacterFace id={character.id} name={character.name} character={full} />
        <span className="flex min-w-0 flex-col">
          <span className="type-label font-semibold break-words text-ink-heading">
            {character.name}
          </span>
          <span className="type-meta">{t(`characters.role.${character.role}`)}</span>
        </span>
      </Link>
    </li>
  );
}

/**
 * Renders the section.
 *
 * @param props.page - the plan, from story_plan()
 * @returns the recent characters (or a plain note) and "Open characters"
 */
export function CastAtAGlance({ page }: { page: StoryPlanPage }) {
  const { t } = useAtlasTranslation();
  const { cast } = useStoryCast(page.story.slug);
  const castAddress = `/plan/s/${page.story.slug}/characters`;
  return (
    <AtlasFlatSection
      headingId="atlas-cast-glance-heading"
      heading={t('characters.heading')}
      note={t('glance.editedRecently')}
      look="box"
    >
      {page.cast.recent.length === 0 ? (
        <p className="m-0 type-body text-ink-muted">{t('characters.glance.none')}</p>
      ) : (
        <ul
          aria-label={t('characters.glance.recentList')}
          className="m-0 flex list-none flex-col gap-1 p-0"
        >
          {page.cast.recent.map((character) => (
            <CastRow
              key={character.id}
              character={character}
              address={`${castAddress}/${character.id}`}
              full={cast?.characters.find((candidate) => candidate.id === character.id) ?? null}
            />
          ))}
        </ul>
      )}
      <Link to={castAddress} className="self-start text-link underline">
        {t('characters.glance.open')}
      </Link>
    </AtlasFlatSection>
  );
}
