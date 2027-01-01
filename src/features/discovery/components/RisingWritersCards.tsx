/**
 * RisingWritersCards: "New and rising writers" on the Read page, three writer cards in a row
 * (NEWLOOK-4, board A04 of the website new look, approved by Robert on 4 Dec 2026, 19:39 UTC).
 *
 * Who shows it: DiscoverPage, where the word "writers" sits in the discover_shelves setting.
 * What it shows: the heading with "View N" (N rising writers; it opens the list of their stories), then
 * three Isabelline cards, each the writer's 56 px face, the name (an underlined link to the
 * profile), the writer's own headline (or "Writes fiction"), "2 stories · 640 followers" when the
 * database gives the totals, and a small "+ Follow". Phones stack the cards.
 * What it calls: useRisingWriters (rising_writers()), PersonAvatar, FollowButton and the story list
 * address of "rising" for View.
 */
import { useId } from 'react';
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { FollowButton } from '@/features/people/components/FollowButton';
import { hasSome } from '@/lib/publicCounts';

import type { RisingWriter } from '../api/risingWriters';
import { useRisingWriters } from '../hooks/useRisingWriters';
import { listAddress, plainList } from '../lib/listAddresses';
import { writerLine } from '../lib/writerLine';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/** How many cards the row shows (board A04 draws three). */
const cardsShown = 3;

/**
 * "2 stories · 640 followers", from the totals the database gave.
 *
 * @param writer - the writer
 * @param t - the discovery namespace's translate function
 * @param language - the interface language, for the numbers
 * @returns the line, or null when there is neither a story nor a follower to count
 */
function totalsLine(
  writer: RisingWriter,
  t: ReturnType<typeof useDiscoveryTranslation>['t'],
  language: string,
): string | null {
  const parts: string[] = [];
  const format = new Intl.NumberFormat(language);
  // Each total joins from the first one on, so the card never shows a zero (S1-E20-02).
  if (hasSome(writer.storyCount)) {
    parts.push(
      t('risingWriters.stories', {
        count: writer.storyCount,
        formatted: format.format(writer.storyCount),
      }),
    );
  }
  if (hasSome(writer.followerCount)) {
    parts.push(
      t('risingWriters.followers', {
        count: writer.followerCount,
        formatted: format.format(writer.followerCount),
      }),
    );
  }
  return parts.length === 0 ? null : parts.join(' · ');
}

/**
 * One writer's card.
 *
 * @param props.writer - the writer
 * @returns the list item
 */
function WriterCard({ writer }: { writer: RisingWriter }) {
  const { t, i18n } = useDiscoveryTranslation();
  const profile = `/u/${encodeURIComponent(writer.handle)}`;
  const line = writerLine(writer, t, i18n.language);
  const totals = totalsLine(writer, t, i18n.language);
  return (
    <li className="flex min-w-0 flex-col items-start gap-3 rounded-card bg-surface p-6">
      {/* The face repeats the name's link, so it is hidden from screen readers and the keyboard. */}
      <Link to={profile} aria-hidden="true" tabIndex={-1} className="no-underline">
        <PersonAvatar name={writer.displayName} handle={writer.handle} size="spotlight" />
      </Link>
      <div className="flex min-w-0 flex-col">
        <Link
          to={profile}
          className="type-label font-semibold break-words text-ink-heading underline underline-offset-[3px]"
        >
          {writer.displayName}
        </Link>
        {line !== null && <p className="m-0 type-body text-ink">{line}</p>}
        {totals !== null && <p className="m-0 type-meta text-ink-muted">{totals}</p>}
      </div>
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
 * Renders the row, or nothing while no writer is rising.
 *
 * @returns the section or null
 */
export function RisingWritersCards() {
  const { t, i18n } = useDiscoveryTranslation();
  const headingId = useId();
  const { writers } = useRisingWriters();
  if (writers.length === 0) return null;
  // The number the way the page's language writes it: "View 1,200", "1.200 ansehen".
  const writtenCount = new Intl.NumberFormat(i18n.language).format(writers.length);
  return (
    <section aria-labelledby={headingId}>
      <div className="mb-4 flex items-center justify-between gap-4">
        <h2 id={headingId} className="m-0 type-h2">
          {t('risingWriters.title')}
        </h2>
        <Link
          to={listAddress(plainList('rising'))}
          className="whitespace-nowrap type-label font-semibold text-link underline underline-offset-[3px]"
        >
          {/* "View 18": how many writers are rising; it opens the list of their stories. */}
          {t('shelf.viewCount', { ns: 'common', count: writtenCount })}
          <span className="sr-only"> {t('risingWriters.title')}</span>
        </Link>
      </div>
      <ul className="m-0 grid list-none grid-cols-1 gap-4 p-0 sm:grid-cols-3">
        {writers.slice(0, cardsShown).map((writer) => (
          <WriterCard key={writer.handle} writer={writer} />
        ))}
      </ul>
    </section>
  );
}
