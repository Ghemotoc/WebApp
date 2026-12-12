/**
 * AtlasSearchPage: /plan/s/:storySlug/search?q=…, the results of one search across the open
 * story (story S1-E17-30; redrawn as board E34 in user stories bundle 6, story 6.15).
 *
 * The Story Atlas frame, as board E34 draws it (NEWLOOK-8b): the top bar's search field holds the
 * query, the heading "Search this story" has the count line under it ("9 results for
 * “register”", announced when results arrive), then one section a type, one under another
 * (characters, story world entries, chapters, scenes, questions and ideas, timeline events,
 * marketing notes), each with its name, its count beside it and rows between hairlines: the
 * item's title as a link and the snippet with the match marked. Too short, nothing found and a
 * failure each say so in the same announced line. The right column, "Search in", narrows the
 * results by part of the plan, every part ticked to start. No section is current in the left
 * column. Only the writer sees any of it.
 * Who calls it: src/app/router.tsx (loaded only when a writer opens it). What it calls:
 * useStorySearch → search_story(); lib/searchGroups.ts; SearchResultItem; AtlasSearchParts;
 * useMyStories for the top bar and the story's title.
 */
import { useState } from 'react';
import { useParams, useSearchParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import { shortestSearch } from '../api/search';
import { useStorySearch } from '../hooks/useStorySearch';
import {
  groupSearchResults,
  resultsInParts,
  searchParts,
  type SearchGroup,
  type SearchPart,
} from '../lib/searchGroups';
import { writeAddressFor } from '../lib/writeAddress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasPageHeading } from './AtlasPageHeading';
import { AtlasFrame } from './AtlasFrame';
import { AtlasSearchParts } from './AtlasSearchParts';
import { SearchResultItem } from './SearchResultItem';

/** One type's results: its name with the count beside it, then a row each between hairlines. */
function ResultGroup({ slug, query, group }: { slug: string; query: string; group: SearchGroup }) {
  const { t } = useAtlasTranslation();
  return (
    <section aria-labelledby={`atlas-search-${group.kind}`} className="flex min-w-0 flex-col gap-1">
      <h2
        id={`atlas-search-${group.kind}`}
        className="m-0 font-heading type-heading font-semibold break-words text-ink-heading"
      >
        {t(`search.kinds.${group.kind}`)}{' '}
        <span className="font-body type-meta font-normal text-ink-muted">
          {group.results.length}
        </span>
      </h2>
      <ul className="m-0 list-none p-0">
        {group.results.map((result) => (
          <SearchResultItem
            key={`${result.kind}-${result.ref}`}
            slug={slug}
            result={result}
            query={query}
          />
        ))}
      </ul>
    </section>
  );
}

/**
 * The line under the heading: too short, nothing found, no part ticked or the count of the
 * results in the ticked parts (board E34).
 */
function useStatusLine(
  state: ReturnType<typeof useStorySearch>,
  query: string,
  shownCount: number,
  ticked: readonly SearchPart[],
): string {
  const { t } = useAtlasTranslation();
  if (state.isTooShort) return t('search.tooShort', { count: shortestSearch });
  if (state.results === undefined || state.results === null || state.loadFailed) return '';
  if (state.results.length === 0) return t('search.nothing', { query });
  if (ticked.length === 0) return t('search.side.noneTicked');
  return t('search.count', { count: shownCount, query });
}

/**
 * The heading with its announced line, then the groups. The line is one live region that stays
 * on the page, so a screen reader hears each new count (story 6.15).
 */
function SearchBody({
  slug,
  query,
  ticked,
}: {
  slug: string;
  query: string;
  ticked: readonly SearchPart[];
}) {
  const { t } = useAtlasTranslation();
  const trimmed = query.trim();
  const search = useStorySearch(slug, query);
  const hasResults = !search.isTooShort && Array.isArray(search.results);
  const shown = hasResults ? resultsInParts(search.results ?? [], ticked) : [];
  const statusLine = useStatusLine(search, trimmed, shown.length, ticked);
  const statusNote = (
    <span role="status" data-testid="atlas-search-status" className="break-words">
      {statusLine}
    </span>
  );
  return (
    <>
      <AtlasPageHeading title={t('search.heading')} note={statusNote} />
      {search.loadFailed && <Notice tone="error">{t('search.failed')}</Notice>}
      {search.results === null && <Notice tone="error">{t('notFound')}</Notice>}
      {groupSearchResults(shown).map((group) => (
        <ResultGroup key={group.kind} slug={slug} query={trimmed} group={group} />
      ))}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the search page, or a plain message when signed out
 */
export function AtlasSearchPage() {
  const { t } = useAtlasTranslation();
  const { storySlug = '' } = useParams();
  const [searchParams] = useSearchParams();
  const query = searchParams.get('q') ?? '';
  const { userId, isKnown } = useSession();
  const { stories } = useMyStories();
  const story = stories.find((candidate) => candidate.slug === storySlug);
  // "Search in": every part ticked to start (board E34).
  const [ticked, setTicked] = useState<SearchPart[]>([...searchParts]);

  if (!isKnown) return <PagePlaceholder shape="list" />;
  return (
    <AtlasFrame
      slug={storySlug}
      writeAddress={writeAddressFor(story)}
      section={null}
      showsChrome={userId !== null}
      aside={
        userId === null ? undefined : <AtlasSearchParts ticked={ticked} onChange={setTicked} />
      }
    >
      <title>{t('search.documentTitle', { query })}</title>
      {userId === null && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {userId !== null && (
        // Board E34: 40 px between the heading and each group (32 on the scale).
        <div className="flex min-w-0 flex-col gap-8">
          <SearchBody slug={storySlug} query={query} ticked={ticked} />
        </div>
      )}
    </AtlasFrame>
  );
}
