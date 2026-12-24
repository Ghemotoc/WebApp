/**
 * WriterSideBox: a bordered side box of three writers to follow (NEWLOOK-4 and NEWLOOK-4c, boards
 * A04 "Writers to follow this week" and A07 "Writers to try" of the website new look, approved by
 * Robert on 4 Dec 2026, 19:39 UTC; the kit's `.lbox` with `.prows`).
 *
 * Who shows it: ReadWritersToFollow (Read's side column) and SearchPage (Search's side column).
 * What it shows: the heading and one row per writer: the face (a link to the profile), the name,
 * the writer's line (writerLine: their headline, or their genre with their totals) and a small
 * "+ Follow" button. A visitor's Follow button sends them to log in (FollowButton). Nothing shows
 * while there are no writers.
 * What it calls: PersonAvatar, FollowButton and writerLine.
 */
import { useId } from 'react';
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { FollowButton } from '@/features/people/components/FollowButton';

import type { RisingWriter } from '../api/risingWriters';
import { writerLine } from '../lib/writerLine';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/** How many writers the box shows (boards A04 and A07 draw three). */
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
      {/* The button drops below the name when the longest word beside it has no room (S1-E18-06). */}
      <span className="flex min-w-0 flex-1 flex-wrap items-center gap-3">
        <span className="flex w-min min-w-0 flex-auto flex-col">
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
      </span>
    </li>
  );
}

/**
 * Renders the box, or nothing while nobody is suggested.
 *
 * @param props.title - the box's heading
 * @param props.writers - the writers, best first; the box shows the first three
 * @returns the section or null
 */
export function WriterSideBox({ title, writers }: { title: string; writers: RisingWriter[] }) {
  const headingId = useId();
  const shown = writers.slice(0, writersShown);
  if (shown.length === 0) return null;
  return (
    <section
      aria-labelledby={headingId}
      className="flex flex-col gap-3 rounded-card border border-hairline bg-paper p-6"
    >
      <h2 id={headingId} className="m-0 type-subheading">
        {title}
      </h2>
      <ul className="m-0 flex list-none flex-col p-0">
        {shown.map((writer) => (
          <WriterRow key={writer.handle} writer={writer} />
        ))}
      </ul>
    </section>
  );
}
