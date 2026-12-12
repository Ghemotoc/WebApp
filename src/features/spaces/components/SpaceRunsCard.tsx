/**
 * SpaceRunsCard: "Who runs it": the owner and the moderators with their powers, then "Every
 * moderator action is logged." (bundle FORUMS-2, parts a and b; S1-E8-06 and S1-E8-07). Board F08
 * of the website new look (NEWLOOK-9b): a box with a hairline edge under the space's rules, each
 * person a row with a 40 px face, the name and the role, split by hairlines (the kit's .spmini).
 * Who shows it: SpacePage. What it calls: useSpaceModerators → space_moderators(); the owner comes
 * with the space.
 */
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import type { ForumPerson } from '@/features/forums/api/forumThreads';
import { nameOf } from '@/features/forums/lib/forumPeople';

import type { Space } from '../api/spaces';
import { useSpaceModerators } from '../hooks/useSpaceModeration';
import { powerKeys } from '../lib/spacePowers';
import { useSpacesTranslation } from '../registerSpacesTranslations';

/**
 * One person: the 40 px face, the name and the role, the whole row a link to their profile.
 *
 * @param props.person - the owner or a moderator (null for a deleted account)
 * @param props.role - "Owner" or "Moderator · posts and members"
 * @returns the list item
 */
function RunsPerson({ person, role }: { person: ForumPerson; role: string }) {
  const { t } = useSpacesTranslation();
  const name = nameOf(person, t('row.ownerDeleted'));
  const inside = (
    <>
      <PersonAvatar name={name} handle={person?.handle ?? null} size="about" />
      <span className="flex min-w-0 flex-col">
        <span className="type-label font-semibold break-words text-ink-heading">{name}</span>
        <span className="type-meta text-ink-muted">{role}</span>
      </span>
    </>
  );
  const rowClasses = 'grid grid-cols-[40px_minmax(0,1fr)] items-center gap-3 py-3';
  return (
    <li className="border-b border-hairline last:border-b-0">
      {person === null ? (
        <span className={rowClasses}>{inside}</span>
      ) : (
        <Link to={`/u/${person.handle}`} className={`${rowClasses} no-underline hover:underline`}>
          {inside}
        </Link>
      )}
    </li>
  );
}

/**
 * Renders the box.
 *
 * @param props.space - the space
 * @returns the box with the owner, the moderators and the note
 */
export function SpaceRunsCard({ space }: { space: Space }) {
  const { t, i18n } = useSpacesTranslation();
  const moderators = useSpaceModerators(space.slug);
  const listFormat = new Intl.ListFormat(i18n.language, { type: 'conjunction' });
  return (
    <section
      aria-labelledby="space-runs-heading"
      className="flex flex-col gap-3 rounded-card border border-hairline p-5"
    >
      <h2 id="space-runs-heading" className="m-0 type-subheading">
        {t('runs.title')}
      </h2>
      <ul className="m-0 list-none p-0">
        <RunsPerson person={space.owner} role={t('runs.owner')} />
        {(moderators.data ?? []).map((moderator) => (
          <RunsPerson
            key={moderator.person?.handle ?? 'deleted'}
            person={moderator.person}
            role={t('runs.moderator', {
              powers: listFormat.format(powerKeys(moderator.powers).map((key) => t(key))),
            })}
          />
        ))}
      </ul>
      <p className="m-0 type-meta text-ink-muted">{t('runs.note')}</p>
    </section>
  );
}
