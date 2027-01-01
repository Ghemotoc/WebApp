/**
 * SpacesCard: the "Spaces" box in Together's side column: the four spaces with the latest
 * activity, then the member's classes, and "Create a space" (bundle FORUMS-2, part a; S1-E8-06).
 * Drawn as a Box (S1-E20-03): "Spaces", then one row per space: its 40 px tile (logo, or banner
 * colour with the space's icon), its name and "214 members · members-only posting". A class the member is in follows
 * as "Private · only class members see it" (only its members see it). Create a space, a quiet
 * button with the plus, and "See 37 spaces" close the box; with no space yet it says what a space
 * is for. "Join a class" lives on the Spaces page and on Write.
 * Who shows it: the forums' ForumsPage and ForumPage, beside the categories. What it calls:
 * useSpaceList (space_list()), BoxCard and SpaceTile.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { BoxCard } from '@/components/ui/BoxCard';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';

import type { Space } from '../api/spaces';
import { useSpaceList } from '../hooks/useSpaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { SpaceTile } from './SpaceTile';

/** How many spaces the box shows. */
const boxSize = 4;

/** How many are read for it: enough to leave the classes out and still show four. */
const readSize = 12;

/**
 * The line under a space's name: its members and who may post, or for a class that it is private.
 *
 * @returns the facts
 */
function useSpaceFacts(space: Space): MetaFact[] {
  const { t } = useSpacesTranslation();
  if (space.kind === 'class') return [{ text: t('cover.private') }, { text: t('cover.classOnly') }];
  const posting = space.posting === 'members' ? t('mini.membersOnly') : t('mini.anyonePosts');
  return [{ text: t('cover.members', { count: space.memberCount }) }, { text: posting }];
}

/**
 * One row: the tile, the name and its line, all one link to the space.
 *
 * @returns the list item
 */
function SpaceMiniRow({ space }: { space: Space }) {
  const facts = useSpaceFacts(space);
  return (
    <li className="border-b border-hairline last:border-b-0">
      <Link
        to={`/spaces/${space.slug}`}
        className="grid grid-cols-[40px_minmax(0,1fr)] items-center gap-3 py-2 no-underline"
      >
        <SpaceTile space={space} size="small" />
        <span className="flex min-w-0 flex-col">
          <span className="type-meta font-semibold break-words text-ink-heading">{space.name}</span>
          <MetaLine facts={facts} />
        </span>
      </Link>
    </li>
  );
}

/**
 * The spaces to list: the four latest open spaces, then the member's classes.
 *
 * @returns the list (null while loading), whether it failed and how many spaces there are
 */
function useBoxSpaces() {
  const list = useSpaceList(readSize);
  const joined = useSpaceList(readSize, { sort: 'latest', joined: true });
  // Classes show only from the member's own list, and only to their members (user story 7.1).
  const open = (list.spaces ?? []).filter((space) => space.kind !== 'class').slice(0, boxSize);
  const classes = (joined.spaces ?? []).filter((space) => space.kind === 'class');
  const spaces = list.spaces === null ? null : [...open, ...classes];
  return { spaces, loadFailed: list.loadFailed, total: list.total };
}

/**
 * Renders the box.
 *
 * @returns a section with the spaces and Create a space
 */
export function SpacesCard() {
  const { t } = useSpacesTranslation();
  const { spaces, loadFailed, total } = useBoxSpaces();
  return (
    <BoxCard
      title={t('title')}
      action={
        <>
          <Link to="/spaces/new" className={buttonClassName({ variant: 'secondary' })}>
            <ActionIcon name="plus" size={20} />
            {t('create')}
          </Link>
          {total > 0 && (
            <Link to="/spaces" className="type-label text-link underline">
              {t('seeAll', { count: total })}
            </Link>
          )}
        </>
      }
    >
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {/* With no space yet, the box says what a space is instead of that there is none. */}
      {spaces !== null && spaces.length === 0 && <p className="m-0">{t('cardLine')}</p>}
      {spaces !== null && spaces.length > 0 && (
        <ul aria-label={t('title')} className="m-0 list-none p-0">
          {spaces.map((space) => (
            <SpaceMiniRow key={space.id} space={space} />
          ))}
        </ul>
      )}
    </BoxCard>
  );
}
