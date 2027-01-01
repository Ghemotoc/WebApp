/**
 * ForumSearchResultRow: one thread or post a forum search found (bundle FORUMS-1, part f;
 * S1-E8-10; drawn as board F02 in BOOKS-7).
 *
 * Board F02 (NEWLOOK-9b; kit .fores): one meta line first ("Thread · First chapters · inkwolf ·
 * 14 Oct · 23 replies", or "Post 3 · First chapters · poppyverse · 14 Oct"), then the thread's
 * title as a link to the post itself (?post=N, which the thread page scrolls to), "Re: " before it
 * for a reply (a post after the first), and the start of the words. The words searched are marked
 * in yellow in the title and the words, which stay unchanged.
 * A deleted account shows as "Deleted account"; a user ID never.
 * Who uses it: ForumSearchPage and the site search's Together tab. What it calls: MetaLine, MarkedText (the search feature's marks)
 * and the forum address and date helpers.
 */
import { Link } from 'react-router';

import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { MarkedText } from '@/features/search/components/MarkedText';
import { hasSome } from '@/lib/publicCounts';

import type { ForumSearchResult } from '../api/forumSearch';
import { postAddress } from '../lib/forumAddresses';
import { threadDay } from '../lib/forumDates';
import { nameOf } from '../lib/forumPeople';
import { useForumsTranslation } from '../registerForumsTranslations';

/**
 * The facts under the title: what was found, where, by whom, when, and a thread's replies.
 *
 * @param result - the thread or post found
 * @returns the meta line's facts
 */
function useResultFacts(result: ForumSearchResult): MetaFact[] {
  const { t, i18n } = useForumsTranslation();
  const name = nameOf(result.author, t('person.deleted'));
  const day = threadDay(result.createdAt, i18n.language);
  if (result.kind === 'post') {
    return [
      { text: t('search.kindPost', { number: result.postNumber }), kind: 'state' },
      { text: result.forumName },
      { text: name },
      { text: day },
    ];
  }
  return [
    { text: t('search.kindThread'), kind: 'state' },
    { text: result.forumName },
    { text: name },
    { text: day },
    // An empty text is left out by MetaLine: no "0 replies" (S1-E20-02).
    { text: hasSome(result.replyCount) ? t('list.replies', { count: result.replyCount }) : '' },
  ];
}

/**
 * Renders the row.
 *
 * @param props.result - the thread or post found
 * @param props.term - the words searched, to mark
 * @returns a list item
 */
export function ForumSearchResultRow({
  result,
  term,
}: {
  result: ForumSearchResult;
  term: string;
}) {
  const { t } = useForumsTranslation();
  const facts = useResultFacts(result);
  // A thread opens at its start; a post at itself.
  const address = postAddress(result.forumSlug, result.threadNumber, result.postNumber);
  // A reply's title reads "Re: …"; a thread's first post keeps the title itself.
  const isReply = result.kind === 'post' && result.postNumber > 1;
  const title = isReply
    ? t('search.replyTitle', { title: result.threadTitle })
    : result.threadTitle;
  return (
    <li className="flex flex-col gap-1 border-t border-hairline py-4">
      <MetaLine facts={facts} />
      <Link
        to={address}
        className="type-label break-words text-ink-heading no-underline underline-offset-2 hover:underline"
      >
        <MarkedText text={title} term={term} />
      </Link>
      {result.snippet !== '' && (
        <p className="m-0 type-body break-words text-ink">
          <MarkedText text={result.snippet} term={term} />
        </p>
      )}
    </li>
  );
}
