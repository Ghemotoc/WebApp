/**
 * OtherLists: "Other lists" in the side column of a story list page (NEWLOOK-4b, board A05 of the
 * website new look, approved by Robert on 4 Dec 2026, 19:39 UTC; user story 1.5).
 *
 * Who shows it: StoryListPage, beside a list named by its kind alone (Popular, Recently updated,
 * Completed…). What it shows: a bordered box on the page colour with the heading and three rows,
 * each a whole-row link with the list's title in bold, one short line under it and a chevron
 * (the kit's `.lbox` and `.words`). The list the reader is on is left out.
 * What it calls: offeredLists (lib/otherLists.ts), listAddress and plainList (the lists'
 * addresses); nothing from the database.
 */
import { useId } from 'react';
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { otherListsShown } from '@/lib/otherListsInOrder';

import type { ListKind } from '../api/storyLists';
import { listAddress, plainList } from '../lib/listAddresses';
import { offeredLists } from '../lib/otherLists';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/**
 * One row: the list's title, its short line and a chevron, all one link.
 *
 * @param props.kind - the list the row opens
 * @returns the list item
 */
function OtherListRow({ kind }: { kind: ListKind }) {
  const { t } = useDiscoveryTranslation();
  // The list opens in the address's language (S1-E5-35).
  const inPageLanguage = useWebsiteLink();
  return (
    <li className="border-b border-border">
      <Link
        to={inPageLanguage(listAddress(plainList(kind)))}
        className="flex min-h-14 items-center gap-3 px-1 py-3 text-ink no-underline"
      >
        <span className="flex min-w-0 flex-1 flex-col">
          <span className="type-label font-semibold break-words text-ink-heading">
            {t(`lists.${kind}`)}
          </span>
          {/* The list's short line ("Most read and liked"), which said the same above the title
              before board A05 gave the title a whole sentence. */}
          <span className="type-meta break-words text-ink-muted">{t(`lists.${kind}Eyebrow`)}</span>
        </span>
        <ChevronRightIcon size={16} />
      </Link>
    </li>
  );
}

/**
 * Renders the box for a page, leaving out the page's own list.
 *
 * @param props.currentKind - the list the reader is on
 * @returns the section
 */
export function OtherLists({ currentKind }: { currentKind: ListKind }) {
  const { t } = useDiscoveryTranslation();
  const headingId = useId();
  const kinds = offeredLists.filter((kind) => kind !== currentKind).slice(0, otherListsShown);
  return (
    <section aria-labelledby={headingId} className="rounded-card border border-border bg-paper p-6">
      <h2 id={headingId} className="m-0 mb-3 type-subheading text-ink-heading">
        {t('seeAll.otherLists')}
      </h2>
      <ul className="m-0 list-none border-t border-border p-0">
        {kinds.map((kind) => (
          <OtherListRow key={kind} kind={kind} />
        ))}
      </ul>
    </section>
  );
}
