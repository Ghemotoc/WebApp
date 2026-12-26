/**
 * ProfileStoriesPage: every story a writer published, from "See every story" on their profile and
 * "More by" at the end of a story (board C05, bundle 3 of "Build: the full design as user
 * stories"; Robert, 25 Nov 2026, 09:50 UTC: no widget missing between the canvas and the live
 * site).
 *
 * Who shows it: the router, at /u/:handle/stories.
 * What it shows (board C05, NEWLOOK-6): the profile's band and tabs ("Stories 7" current), then two
 * columns from 1024 px: on the left Ongoing, Completed and Both in the small segmented track (Both
 * by default, kept in ?status= so a shared link or the Back button keeps the choice) with "Newest
 * update first" at the right, one ProfileStoryRow per story, 20 at a time with "Show 20 more", and
 * the wide ad slot; on the right "In numbers" and the side box ad slot. Follow shows only for
 * someone signed in who isn't the writer. When the profile can't be shown the page says "This
 * profile isn't available".
 * What it calls: useWriterProfile → get_writer_profile(), and useStoryList → browse_stories() with
 * the 'writer' list, which already leaves out what this reader may not see (rating, blocks,
 * moderation) and filters by status in the database.
 */
import { useParams, useSearchParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { CompactSegments } from '@/components/ui/CompactSegments';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { useSession } from '@/features/auth/hooks/useSession';
import type { CompletionStatus, ListRequest } from '@/features/discovery/api/storyLists';
import { useStoryList } from '@/features/discovery/hooks/useStoryList';
import { storiesPerPage } from '@/lib/pageNumbers';
import { everyLanguage } from '@/lib/storyListQuestion';

import type { WriterProfile } from '../api/writerProfile';
import { useWriterProfile } from '../hooks/useWriterProfile';
import { usePeopleTranslation } from '../registerPeopleTranslations';

import { ProfileBand } from './ProfileBand';
import { ProfileStats } from './ProfileStats';
import { ProfileStoryRow } from './ProfileStoryRow';
import { ProfileTabs } from './ProfileTabs';
import { ProfileUnavailable } from './ProfileUnavailable';

/** The three choices the board draws, in its order. */
const statusChoices = ['ongoing', 'completed', 'both'] as const;

/** One of the choices. */
type StatusChoice = (typeof statusChoices)[number];

/**
 * Reads the choice from the address; anything else is Both, the board's default.
 *
 * @param value - ?status= as typed
 * @returns the choice
 */
function statusChoiceFrom(value: string | null): StatusChoice {
  if (value === 'ongoing' || value === 'completed') return value;
  return 'both';
}

/**
 * The status the database filters by: none for Both.
 *
 * @param choice - the reader's choice
 * @returns ongoing, completed or null
 */
function completionFor(choice: StatusChoice): CompletionStatus | null {
  if (choice === 'both') return null;
  return choice;
}

/** The choice, kept in ?status= (Both leaves the address clean). */
function useStatusChoice() {
  const [searchParams, setSearchParams] = useSearchParams();
  const choice = statusChoiceFrom(searchParams.get('status'));
  const choose = (next: StatusChoice) => {
    // Replace, not push: switching tabs shouldn't fill the Back button's history.
    setSearchParams(next === 'both' ? {} : { status: next }, { replace: true });
  };
  return { choice, choose };
}

/** What the rows need. */
interface WriterStoryRowsProps {
  profile: WriterProfile;
  choice: StatusChoice;
}

/** The line shown when a tab holds no story. */
function NoStoriesLine({ profile, choice }: WriterStoryRowsProps) {
  const { t } = usePeopleTranslation();
  const key = {
    ongoing: 'stories.noneOngoing',
    completed: 'stories.noneCompleted',
    both: 'profile.noStoriesBody',
  } as const;
  return (
    <p className="m-0 py-4 type-body text-ink-muted">
      {t(key[choice], { name: profile.displayName })}
    </p>
  );
}

/**
 * The writer's stories for one tab, 20 at a time.
 *
 * @returns the rows and "Show 20 more", a wait, a line when there is none, or an error
 */
function WriterStoryRows({ profile, choice }: WriterStoryRowsProps) {
  const { t } = usePeopleTranslation();
  const { userId } = useSession();
  // Step 1: the 'writer' list, every language (the reader came for this writer), the status
  // filtered in the database so "Show 20 more" pages through the tab, not through every story.
  const request: ListRequest = {
    kind: 'writer',
    key: profile.handle,
    categorySlug: null,
    completion: completionFor(choice),
    languageCode: everyLanguage,
    sortOrder: null,
  };
  const list = useStoryList(request);
  if (list.loadFailed) return <Notice tone="error">{t('stories.loadFailed')}</Notice>;
  if (!list.isLoaded) return null;
  if (list.stories.length === 0) return <NoStoriesLine profile={profile} choice={choice} />;
  // Step 2: covers worked out together so neighbours never share a design (S1-E3-13).
  const covers = designsForRow(list.stories);
  return (
    <div className="flex flex-col items-center gap-6">
      <ul className="m-0 w-full list-none border-t border-border p-0">
        {list.stories.map((story, index) => (
          <ProfileStoryRow
            key={story.slug}
            story={story}
            cover={covers[index] ?? resolveCoverChoice(story)}
            // As on the profile: a visitor has one "Log in to follow" beside the name already.
            showsFollow={userId !== null && !profile.isMe}
          />
        ))}
      </ul>
      {list.hasMore && (
        <Button variant="secondary" disabled={list.isLoadingMore} onClick={list.loadMore}>
          {list.isLoadingMore
            ? t('stories.loadingMore')
            : t('stories.loadMore', { count: storiesPerPage })}
        </Button>
      )}
    </div>
  );
}

/** The three choices in the small track, with "Newest update first" at the right, and the rows. */
function WriterStories({ profile }: { profile: WriterProfile }) {
  const { t } = usePeopleTranslation();
  const { choice, choose } = useStatusChoice();
  const options = statusChoices.map((value) => ({ value, label: t(`stories.${value}`) }));
  return (
    <section aria-labelledby="writer-stories-heading" className="flex min-w-0 flex-col gap-4">
      {/* The board draws no heading here (the tab says it); screen readers still get one. */}
      <h2 id="writer-stories-heading" className="sr-only">
        {t('profile.storiesHeading', { name: profile.displayName })}
      </h2>
      <div className="flex flex-wrap items-center justify-between gap-3">
        <CompactSegments
          legend={t('stories.statusLegend')}
          name="writer-stories-status"
          options={options}
          value={choice}
          onChange={choose}
        />
        <p className="m-0 type-meta text-ink-muted">{t('stories.order')}</p>
      </div>
      <WriterStoryRows profile={profile} choice={choice} />
    </section>
  );
}

/** The two columns from 1024 px (board C05's `.pcols`: the rest and 480 px, 48 px apart). */
const columnsClasses =
  'grid gap-12 pt-8 pb-12 min-[1024px]:grid-cols-[minmax(0,1fr)_480px] min-[1024px]:items-start';

/**
 * The tab's two columns: the stories and the wide ad, then In numbers and the side box ad.
 *
 * @param props.profile - the profile
 * @returns the columns
 */
function StoriesTab({ profile }: { profile: WriterProfile }) {
  return (
    <>
      <ProfileTabs handle={profile.handle} storyCount={profile.counts.stories} current="stories" />
      <PageContainer className={columnsClasses}>
        <div className="flex min-w-0 flex-col gap-8">
          <WriterStories profile={profile} />
          {/* The wide ad slot under the rows (S1-E12-01), the profile's own placements. */}
          <PageAdSlot pageKey="profile" position={1} />
        </div>
        <div className="flex min-w-0 flex-col gap-6">
          <ProfileStats profile={profile} />
          {/* The 300×250 side box under the numbers (board C05). */}
          <PageAdSlot pageKey="profile" position={2} />
        </div>
      </PageContainer>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the header and the stories, a wait, or "not available"
 */
export function ProfileStoriesPage() {
  const { t } = usePeopleTranslation();
  const { handle = '' } = useParams();
  const { profile, isLoaded, loadFailed } = useWriterProfile(handle);
  if (loadFailed) {
    return (
      <PageContainer className="pt-12 pb-6">
        <Notice tone="error">{t('profile.loadFailed')}</Notice>
      </PageContainer>
    );
  }
  if (!isLoaded) return <PagePlaceholder shape="list" />;
  if (profile === null) {
    return (
      <PageContainer className="tmc-rise pt-12 pb-6">
        <ProfileUnavailable />
      </PageContainer>
    );
  }
  return (
    <div className="tmc-rise">
      <title>{t('stories.documentTitle', { name: profile.displayName })}</title>
      <ProfileBand profile={profile} />
      {!profile.iBlocked && <StoriesTab profile={profile} />}
    </div>
  );
}
