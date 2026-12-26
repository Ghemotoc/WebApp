/**
 * StoryListPage: every story of one list, screen 3.10 See all (stories S1-E5-01, S1-E5-09;
 * design/boards/SeeAll.dc.html).
 *
 * Who shows it: the router, at /discover/all/:listKind (a Discover shelf's "View more"),
 * /discover/c/:categorySlug (a category page), /discover/t/:tag (a tag on the story page; titled
 * "#tag", user story 1.9, board A09), someone's library and /search/stories?q= (every story a
 * search finds, S1-E5-04) and /discover/g/:genreSlug (one genre's popular list, its own address
 * for search engines, SEO-FIX-6), /discover/m/:moodSlug (MOODS-3) and the saved searches
 * /discover/:first/:second[/:third] ("/discover/poetry/sad", SAVED-1). The address decides the list (listFromParams()). A writer's every
 * story, /u/:handle/stories, is ProfileStoriesPage (board C05).
 * What it shows: StoryListHeader (the title, then a lead with the list's sentence, its count and
 * the rating line), the "Filter and sort" button and its panel, then the stories as a grid with
 * "Show 20 more" and the list's page numbers (StoryGrid, PageNumbers; S1-E5-35; Popular and Most shared number their cards in their own order), and
 * beside a list named by its kind alone a side column with "Other lists" (NEWLOOK-4b), with the
 * list's banner across the grid after every two rows (bundle G7e; Robert, 20 Nov 2026; user
 * stories 1.5 and 1.9, boards A05, A06 and A09). Filters
 * and the sort live in the address, so a list can be shared;
 * the sort is also kept for the rest of the visit (S1-E5-02).
 * Nothing on the page depends on what the reader has read (S1-E5-09's legal note); the database
 * leaves out what this reader may not see (ratings, blocks, drafts, moderation).
 * What it calls: useStoryList → browse_stories().
 */
import type { ReactNode } from 'react';
import { Link, useLocation, useParams, useSearchParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Button } from '@/components/ui/Button';
import { EmptyState } from '@/components/ui/EmptyState';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useSession } from '@/features/auth/hooks/useSession';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { pageFromSearch, storiesBefore } from '@/lib/pageNumbers';
import type { SearchTitleKind } from '@/lib/searchTitleWords';
import { useSearchTitle } from '@/lib/useSearchTitle';

import { type ListRequest, type SortOrder } from '../api/storyLists';
import { useWithPopularIn } from '../hooks/usePopularIn';
import {
  pinnedLabelOf,
  pinnedPartsOf,
  withPinnedFilters,
  useListChange,
  usePinnedLabelTitle,
  type PinnedLabel,
} from '../hooks/useGenrePage';
import { useListSearchName } from '../hooks/useListSearchName';
import { useListTitle } from '../hooks/useListTitle';
import { useTitleOfListPart } from '../hooks/useTitleOfListPart';
import { useSavedSearchRoute } from '../hooks/useSavedSearchPage';
import { useStoryList } from '../hooks/useStoryList';
import { listDefaultSort, listFromParams, requestFromAddress } from '../lib/listAddresses';
import { cookbookListOf, isCookbookGenre, withCookbookChips } from '../lib/cookbookChips';
import { hasOtherLists } from '../lib/otherLists';
import { rememberedSort } from '../lib/sortMemory';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { CookbookChipRow } from './CookbookChipRow';
import { DiscoverShelf } from './DiscoverShelf';
import { OtherLists } from './OtherLists';
import { PageNumbers } from './PageNumbers';
import { StoryGrid, type StoryGridAd } from './StoryGrid';
import { PopularInNote } from './PopularInNote';
import { StoryListFilters } from './StoryListFilters';
import { StoryListHeader } from './StoryListHeader';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';
import { everyLanguage } from '@/lib/storyListQuestion';

/** "There is no such list", with the way back to Discover. */
function UnknownList() {
  const { t } = useDiscoveryTranslation();
  return (
    <EmptyState
      title={t('seeAll.unknownList')}
      description={t('seeAll.empty')}
      action={<Link to="/discover">{t('seeAll.discover')}</Link>}
    />
  );
}

/**
 * Whether a genre or a mood narrows the list (S1-E3-01, MOODS-2).
 *
 * @param request - the list
 * @returns true when either is set
 */
function hasLabelFilters(request: ListRequest): boolean {
  return request.genreSlug != null || request.moodSlug != null;
}

/**
 * Whether any filter is set, so an empty list can offer to clear them.
 *
 * @param request - the list
 * @returns true when category, status, language, genre, mood, a rating cap, length or a label
 *   left out narrows it (the last three from user story 1.5)
 */
function hasFilters(request: ListRequest): boolean {
  const narrowsBasics =
    request.categorySlug !== null || request.completion !== null || request.languageCode !== null;
  const narrowsChoices =
    hasLabelFilters(request) ||
    request.highestRating != null ||
    request.storyLength != null ||
    (request.leftOutLabels?.length ?? 0) > 0;
  return narrowsBasics || narrowsChoices;
}

/**
 * The list with every filter taken away, its sort kept.
 *
 * @param request - the list
 * @returns the same list without filters
 */
function withoutFilters(request: ListRequest): ListRequest {
  return {
    ...request,
    categorySlug: null,
    completion: null,
    languageCode: null,
    genreSlug: null,
    moodSlug: null,
    highestRating: null,
    storyLength: null,
    leftOutLabels: [],
    cookbookChips: [],
  };
}

/**
 * The sort the reader picked (S1-E5-02): the address's, else the one picked earlier in this tab
 * (fourth criterion). A list nobody sorted keeps its own order, and only then the classics put the
 * reader's languages first (S1-E5-39; Robert, 27 Nov 2026).
 *
 * @param request - the list as the address gives it
 * @returns the sort, or null when none was picked
 */
function pickedSort(request: ListRequest): SortOrder | null {
  // Search keeps its own "Best match" unless the reader picks another sort on it (S1-E5-04).
  if (request.kind === 'search') return request.sortOrder;
  return request.sortOrder ?? rememberedSort();
}

/**
 * Whether the cards carry their place number (board A05: "1 The Lantern Keeper"). Only a list
 * that is a ranking numbers its cards, and only in its own order: re-sorted by newest, a number
 * would say something untrue.
 *
 * @param request - the list
 * @param sortOrder - the sort in use
 * @returns true for Popular and Most shared in their own order
 */
function isRankedList(request: ListRequest, sortOrder: SortOrder): boolean {
  const isRanking = request.kind === 'popular' || request.kind === 'shared';
  return isRanking && sortOrder === listDefaultSort(request.kind);
}

/**
 * The stories, or why there are none.
 *
 * @param request - the list with its filters
 * @param sortOrder - the sort in use (a ranked list numbers its cards only in its own order)
 * @param list - what useStoryList() answered
 * @param page - the page the address names, or null while a filter narrows the list
 * @param onClearFilters - takes every filter away
 * @returns the grid, an empty state or an error
 */
function ListResults({
  request,
  sortOrder,
  list,
  page,
  onClearFilters,
}: {
  request: ListRequest;
  sortOrder: SortOrder;
  list: ReturnType<typeof useStoryList>;
  page: number | null;
  onClearFilters: () => void;
}) {
  const { t } = useDiscoveryTranslation();
  if (list.loadFailed) return <Notice tone="error">{t('discover.loadFailed')}</Notice>;
  if (!list.isLoaded) return <PagePlaceholder shape="list" isInsidePage />;
  if (list.stories.length > 0) {
    return (
      <>
        <StoryGrid
          stories={list.stories}
          hasMore={list.hasMore}
          isLoadingMore={list.isLoadingMore}
          onLoadMore={list.loadMore}
          ad={gridAdFor(request)}
          cardLines={request.kind === 'classics' ? 'writer' : 'reads'}
          isRanked={isRankedList(request, sortOrder)}
          firstPlace={storiesBefore(page) + 1}
        />
        <PageNumbers current={page} total={list.total} />
      </>
    );
  }
  if (hasFilters(request)) {
    const clear = (
      <Button variant="secondary" onClick={onClearFilters}>
        {t('seeAll.clearFilters')}
      </Button>
    );
    // User story 1.5: "Nothing matches these filters", with Clear filters.
    return <EmptyState title={t('seeAll.nothingMatches')} action={clear} />;
  }
  // User story 1.9 (board A09): a tag nobody uses any more says so, with the way back to Read.
  if (request.kind === 'tag') {
    return (
      <EmptyState
        title={t('seeAll.tagEmpty', { tag: request.key ?? '' })}
        action={<Link to="/discover">{t('seeAll.backToRead')}</Link>}
      />
    );
  }
  return <EmptyState title={t('seeAll.empty')} description={t('discover.empty')} />;
}

/**
 * The list's ad slot (S1-E12-01): a wide banner on every list, as boards A05, A06 and A09 draw it.
 * It is chosen from the list's category, tag and language only; the search term and anyone's
 * username are never sent.
 *
 * @param request - the list with its filters
 * @param isSpaceReserved - true to hold the banner's height while it loads (the classics banner
 *   above the stories); false inside the grid, where a slot that never fills must leave no gap
 * @returns the slot (it draws nothing for a visitor or when there is no ad)
 */
function listAdSlot(request: ListRequest, isSpaceReserved: boolean): ReactNode {
  const isClassics = request.kind === 'classics';
  const context = {
    category: request.kind === 'category' ? request.key : request.categorySlug,
    tag: request.kind === 'tag' ? request.key : null,
    // "Every language" is a filter switched off, not a language, so the ad hears no language.
    language: request.languageCode === everyLanguage ? null : request.languageCode,
  };
  return (
    <PageAdSlot
      pageKey={isClassics ? 'classics' : 'see_all'}
      position={1}
      context={context}
      isSpaceReserved={isSpaceReserved}
    />
  );
}

/**
 * The list's banner inside the grid (bundle G7e; Robert, 20 Nov 2026: "a banner every two rows").
 * StoryGrid puts it across a whole row after every two rows of cards (lib/gridAdPlaces.ts). The
 * classics list already opens with its banner above the stories, so a short classics list has no
 * second one; any other short list ends on its banner, which is still near the top.
 *
 * @param request - the list with its filters
 * @returns the banner and the short-list rule
 */
function gridAdFor(request: ListRequest): StoryGridAd {
  return {
    slot: listAdSlot(request, false),
    isShortListAdded: request.kind !== 'classics',
  };
}

/**
 * A genre page's top (user story 1.6, board A06): "Most read in Fiction" as a row with arrows,
 * then the heading "Fiction stories" over the filtered list. The row ignores the filters below
 * it: it is always the genre's most read, in the reader's languages.
 *
 * @param props.request - the genre's list
 * @param props.genreName - the genre's name, as the title shows it
 * @returns the row and the list's heading
 */
function GenreTop({ request, genreName }: { request: ListRequest; genreName: string }) {
  const { t } = useDiscoveryTranslation();
  const mostRead: ListRequest = {
    kind: 'category',
    key: request.key,
    categorySlug: null,
    completion: null,
    languageCode: null,
    sortOrder: 'popular',
  };
  return (
    <>
      <DiscoverShelf title={t('seeAll.mostReadIn', { genre: genreName })} request={mostRead} />
      <h2 className="m-0 type-heading text-ink-heading">
        {t('seeAll.genreStories', { genre: genreName })}
      </h2>
    </>
  );
}

/**
 * Everything under the header once the list can show: a genre's top, the filter bar, the
 * "Popular in" note, the classics banner and the stories.
 *
 * @param props.request - the list with its filters
 * @param props.sortOrder - the sort in use
 * @param props.list - what useStoryList() answered
 * @param props.page - the page the address names, or null while a filter narrows the list
 * @param props.genreName - the list's title, used on a genre page
 * @param props.onChange - applies a new set of filters
 * @returns the list's body
 */
function ListBody({
  request,
  sortOrder,
  list,
  page,
  genreName,
  onChange,
}: {
  request: ListRequest;
  sortOrder: SortOrder;
  list: ReturnType<typeof useStoryList>;
  page: number | null;
  genreName: string;
  onChange: (next: ListRequest) => void;
}) {
  return (
    <>
      {request.kind === 'category' && <GenreTop request={request} genreName={genreName} />}
      {/* COOK-4e (board K06b): the cookbook chips, on the four cookery genre pages only. */}
      {request.kind === 'popular' && isCookbookGenre(request.genreSlug) && (
        <CookbookChipRow request={request} onChange={onChange} />
      )}
      <StoryListFilters request={request} sortOrder={sortOrder} onChange={onChange} />
      <PopularInNote request={request} rankedCountry={list.popularIn} />
      {/* The classics list's wide banner sits high, above the stories (G7e). */}
      {request.kind === 'classics' && listAdSlot(request, true)}
      <ListResults
        request={request}
        sortOrder={sortOrder}
        list={list}
        page={page}
        onClearFilters={() => onChange(withoutFilters(request))}
      />
    </>
  );
}

/**
 * The page's columns (board A05, the kit's `hm`): the list on the left and, from 1200 px, a
 * 400 px side column with "Other lists" (OtherLists), 48 px apart. A list with no side box keeps
 * one column, as before.
 *
 * @param props.kind - the page's list
 * @param props.children - the header and the list
 * @returns the columns
 */
function ListColumns({ kind, children }: { kind: ListRequest['kind']; children: ReactNode }) {
  const { t } = useDiscoveryTranslation();
  if (!hasOtherLists(kind)) return <div className="flex min-w-0 flex-col gap-8">{children}</div>;
  return (
    <div className="grid grid-cols-1 gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      <div className="flex min-w-0 flex-col gap-10">{children}</div>
      <aside aria-label={t('seeAll.sideLabel')} className="flex min-w-0 flex-col gap-5">
        <OtherLists currentKind={kind} />
      </aside>
    </div>
  );
}

/**
 * The kind of search title a list gets (SEO-FIX-5): a category or tag page gets words for its
 * kind; every other list keeps its name and the site's name.
 *
 * @param kind - the list
 * @returns 'category', 'tag' or null
 */
function searchTitleKindOf(kind: ListRequest['kind'], pinned: PinnedLabel): SearchTitleKind | null {
  // SEO-FIX-6 and MOODS-3: a genre or mood page gets its own words.
  if (pinned?.field === 'saved') return 'saved';
  if (pinned !== null) return pinned.field === 'genreSlug' ? 'genre' : 'mood';
  if (kind === 'category' || kind === 'tag') return kind;
  return null;
}

/**
 * The page for one list, once the address names a real one.
 *
 * @param kind - the list
 * @param listKey - its category, tag or username
 * @returns the page
 */
function KnownListPage({
  kind,
  listKey,
  pinned,
}: {
  kind: ListRequest['kind'];
  listKey: string | null;
  pinned: PinnedLabel;
}) {
  const { t } = useDiscoveryTranslation();
  const { userId, isKnown } = useSession();
  const [search] = useSearchParams();
  // Step 1: the list and its filters come from the address; the sort may come from this tab.
  // SEO-FIX-6 and MOODS-3: on a genre or mood page the path fixes it, whatever the query says.
  const fromAddress = requestFromAddress(kind, listKey, search);
  // SAVED-1: a saved search fixes its form, genre and mood the same way.
  // COOK-4e: the cookbook chips (?cook=), on the four cookery genre pages only.
  const addressRequest = withCookbookChips(withPinnedFilters(fromAddress, pinned), search);
  const listRequest = { ...addressRequest, sortOrder: pickedSort(addressRequest) };
  // The sort the page names: the one picked, else the list's own (popular for most lists).
  const sortOrder = listRequest.sortOrder ?? listDefaultSort(kind);
  // MARKETS-2d: Popular starts on the reader's country; the list waits until that is known.
  const withCountry = useWithPopularIn(listRequest);
  const request = withCountry ?? listRequest;
  // S1-E5-35: "?page=3" starts the list at its 41st story.
  const page = pageFromSearch(search);
  // COOK-4e: with a chip on, the stories come from the cookbooks list, genre kept.
  const list = useStoryList(cookbookListOf(request), withCountry !== null, page);
  const heading = usePinnedLabelTitle(useListTitle(request, list.stories), pinned);
  // SEO-FIX-5: a category or tag page's title gets words for its kind, 50 to 60 characters, as
  // the server writes it; SEARCHWORDS-1 adds the form's words ("Poezie: poezii și versuri ·
  // De citit gratuit · SiteName").
  const searchName = useListSearchName(heading.title, kind, listKey, pinned);
  const searchTitle = useSearchTitle(
    useTitleOfListPart(searchName, page),
    searchTitleKindOf(kind, pinned),
  );
  // Step 2: a filter change rewrites the address in place (no new history entry per click),
  // or opens another genre's page (SEO-FIX-6).
  const changeRequest = useListChange(listRequest.sortOrder, pinned);
  // FOOTER-SEO-1: the footer's summary names the list (a list's row or a saved search's row).
  useFooterPageValues({ listName: heading.title, searchName: heading.title });
  if (heading.isUnknown) return <UnknownList />;
  // Step 3: the following list and "Picked for you" (S1-E2-06) belong to a signed-in reader.
  const isPersonal = kind === 'following' || kind === 'picked';
  const needsLogIn = isPersonal && isKnown && userId === null;
  return (
    <>
      <title>{searchTitle}</title>
      <ListColumns kind={kind}>
        <StoryListHeader
          request={request}
          heading={heading}
          total={needsLogIn ? null : list.total}
          moodIconSlug={pinnedPartsOf(pinned).moodSlug}
        />
        {needsLogIn ? (
          <Notice tone="info">
            {t(kind === 'picked' ? 'seeAll.pickedSignedOut' : 'seeAll.followingSignedOut')}{' '}
            <Link to="/sign-in">{t('seeAll.logIn')}</Link>
          </Notice>
        ) : (
          <ListBody
            request={request}
            sortOrder={sortOrder}
            list={list}
            page={page}
            genreName={heading.title}
            onChange={changeRequest}
          />
        )}
      </ListColumns>
    </>
  );
}

/**
 * A saved-search page, "/discover/poetry/sad" (SAVED-1): the popular list with the form, genre and
 * mood the path fixes, once the moods have loaded to tell a genre from a mood.
 *
 * @param segments - the parts after "/discover/", two or three
 * @returns the list page, nothing while loading, or "There is no such list"
 */
function SavedSearchListPage({ segments }: { segments: readonly string[] }) {
  const route = useSavedSearchRoute(segments);
  if (route.state === 'loading') return null;
  if (route.state === 'unknown') return <UnknownList />;
  return (
    <KnownListPage
      key={segments.join('/')}
      kind="popular"
      listKey={null}
      pinned={{ field: 'saved', parts: route.parts }}
    />
  );
}

/**
 * The parts of a saved-search address ("/discover/:first/:second/:third"), or null on any other.
 *
 * @param params - the route's parts
 * @returns the two or three parts, or null
 */
function savedSearchSegments(params: Record<string, string | undefined>): string[] | null {
  if (params.first === undefined || params.second === undefined) return null;
  return [params.first, params.second, params.third].filter(
    (segment): segment is string => segment !== undefined,
  );
}

/**
 * Renders the page for the list the address names.
 *
 * @returns the list page, or "There is no such list"
 */
export function StoryListPage() {
  const params = useParams();
  const [search] = useSearchParams();
  const { pathname } = useLocation();
  // /search/stories names its list by the term in ?q= (S1-E5-04); the other lists by the path.
  const isSearch = pathname === '/search/stories';
  const list = listFromParams({
    ...params,
    searchTerm: isSearch ? (search.get('q') ?? '') : undefined,
  });
  // SAVED-1: "/discover/poetry/sad" names its list by its two or three filters.
  const segments = savedSearchSegments(params);
  if (segments !== null) {
    return (
      <PageContainer className="tmc-rise flex flex-col gap-8 pt-8 pb-12">
        <SavedSearchListPage segments={segments} />
      </PageContainer>
    );
  }
  return (
    <PageContainer className="tmc-rise flex flex-col gap-8 pt-8 pb-12">
      {list === null ? (
        <UnknownList />
      ) : (
        <KnownListPage
          key={`${list.kind}:${list.key ?? ''}:${params.genreSlug ?? ''}:${params.moodSlug ?? ''}`}
          kind={list.kind}
          listKey={list.key}
          pinned={pinnedLabelOf(params)}
        />
      )}
    </PageContainer>
  );
}
