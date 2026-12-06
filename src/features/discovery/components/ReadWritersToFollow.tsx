/**
 * ReadWritersToFollow: "Writers to follow this week" in the Read page's side column (NEWLOOK-4,
 * board A04 of the website new look, approved by Robert on 4 Dec 2026, 19:39 UTC; user story 1.4).
 *
 * Who shows it: DiscoverPage, in the side column under Continue reading, for members and visitors.
 * What it shows: a bordered box on the page colour with the heading and three rows, each the
 * writer's face (a link to the profile), the name, the writer's own headline (or "Writes fiction"
 * when they wrote none) and a small "+ Follow" button. Staff pick the writers in Stories ›
 * Featured; with no pick it is the week's most followed writers (writers_to_follow_now()). A
 * visitor's Follow button sends them to log in (FollowButton).
 * What it calls: useWritersToFollow (writers_to_follow_now()), PersonAvatar and FollowButton.
 */
import { useId } from 'react';
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { FollowButton } from '@/features/people/components/FollowButton';

import type { RisingWriter } from '../api/risingWriters';
import { useWritersToFollow } from '../hooks/useWritersToFollow';
import { writerLine } from '../lib/writerLine';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/** How many writers the box shows (board A04 draws three). */
const writersShown = 3;

/**
 * One writer's row: face, name and line, then Follow.
 *
 * @param props.writer - the writer
 * @returns the list item
 */
function WriterRow({ writer }: { writer: RisingWriter }) {
  const { t, i18n } = useDiscoveryTranslation();
  const line = writerLine(writer, t, i18n.language);
  const profile = `/u/${encodeURIComponent(writer.handle)}`;
  return (
    <li className="flex items-center gap-3 border-b border-hairline py-3 first:pt-0 last:border-b-0 last:pb-0">
      {/* The face repeats the name's link, so it is hidden from screen readers and the keyboard. */}
      <Link to={profile} aria-hidden="true" tabIndex={-1} className="flex-none no-underline">
        <PersonAvatar name={writer.displayName} handle={writer.handle} size="about" />
      </Link>
      <span className="flex min-w-0 flex-1 flex-col">
        <Link
          to={profile}
          className="type-label font-semibold break-words text-ink-heading no-underline hover:underline"
        >
          {writer.displayName}
        </Link>
        {line !== null && <span className="type-meta text-ink-muted">{line}</span>}
      </span>
      <FollowButton
        target={{ kind: 'writer', handle: writer.handle }}
        targetLabel={writer.displayName}
        size="small"
        showPlus
      />
    </li>
  );
}

/**
 * Renders the box, or nothing while nobody is suggested.
 *
 * @returns the section or null
 */
export function ReadWritersToFollow() {
  const { t } = useDiscoveryTranslation();
  const headingId = useId();
  const writers = useWritersToFollow().writers.slice(0, writersShown);
  if (writers.length === 0) return null;
  return (
    <section
      aria-labelledby={headingId}
      className="flex flex-col gap-3 rounded-card border border-hairline bg-paper p-6"
    >
      <h2 id={headingId} className="m-0 type-subheading">
        {t('writersToFollow.title')}
      </h2>
      <ul className="m-0 flex list-none flex-col p-0">
        {writers.map((writer) => (
          <WriterRow key={writer.handle} writer={writer} />
        ))}
      </ul>
    </section>
  );
}
