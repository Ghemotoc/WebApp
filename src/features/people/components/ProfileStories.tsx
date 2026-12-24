/**
 * ProfileStories: "Stories" on a profile's Overview, the writer's latest stories as covers
 * (story S1-E5-05; board C04, kit `.pgrid4` and `.rlists`; NEWLOOK-6).
 *
 * As drawn: the heading with "View 7" at the right (the Stories tab), then four places in a row:
 * the stories as covers with their title and "Young Adult · ongoing" under each, and, when the person has
 * public bookshelves this reader may see, a box last saying "2 reading lists" with their names,
 * which opens the Lists and bookshelves tab. Two places a line on phones. The database already
 * left out what this reader may not see (rating, blocks, moderation).
 * Who uses it: WriterProfilePage. What it calls: DrawnCover and StoryCoverArt for the covers,
 * designsForRow so neighbours never share a design, useProfileBookshelves →
 * profile_bookshelves() for the box.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { EmptyState } from '@/components/ui/EmptyState';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { wordsInSentence } from '@/lib/wordInSentence';

import type { ProfileStory, WriterProfile } from '../api/writerProfile';
import { useProfileBookshelves } from '../hooks/useProfileActivity';
import { usePeopleTranslation } from '../registerPeopleTranslations';

/** The four places in a row (kit .pgrid4), two on phones. */
const placesGrid = 'm-0 grid list-none grid-cols-2 items-start gap-5 p-0 min-[600px]:grid-cols-4';

/** One story: its cover as a link, the title and "Young Adult · ongoing". */
function StoryPlace({ story, cover }: { story: ProfileStory; cover: DrawnCoverChoice }) {
  const { t, i18n } = useTranslation('writing');
  const status = wordsInSentence(t(`status.${story.completionStatus}`), i18n.language);
  return (
    <li className="flex min-w-0 flex-col">
      <Link to={`/s/${encodeURIComponent(story.slug)}`} className="block no-underline">
        <StoryCoverArt
          story={story}
          className="w-full"
          drawn={
            <DrawnCover
              title={story.title}
              choice={cover}
              size="tile"
              isDecorative
              className="w-full"
            />
          }
        />
        <span className="mt-2 block type-label font-semibold wrap-anywhere text-ink-heading">
          {story.title}
        </span>
      </Link>
      <span className="type-meta text-ink-muted">{`${t(`rating.${story.rating}`)} · ${status}`}</span>
    </li>
  );
}

/** "2 reading lists" with their names, last in the row, when there are public ones. */
function ListsPlace({ handle }: { handle: string }) {
  const { t } = usePeopleTranslation();
  const lists = useProfileBookshelves(handle).data ?? null;
  if (lists === null || lists.length === 0) return null;
  return (
    <li className="min-w-0">
      <Link
        to={`/u/${encodeURIComponent(handle)}/bookshelves`}
        className="flex aspect-[2/3] flex-col justify-center gap-1 rounded-field bg-surface p-4 text-ink-heading no-underline hover:underline"
      >
        <span className="type-label font-semibold">
          {t('overview.readingLists', { count: lists.length })}
        </span>
        <span className="type-meta wrap-anywhere text-ink-muted">
          {lists.map((list) => list.name).join(' · ')}
        </span>
      </Link>
    </li>
  );
}

/** The heading with "View 7" at the right. */
function StoriesHeading({ profile }: { profile: WriterProfile }) {
  const { t, i18n } = usePeopleTranslation();
  const count = profile.counts.stories;
  const shown = new Intl.NumberFormat(i18n.language).format(count);
  return (
    <div className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
      <h2 id="profile-stories-heading" className="m-0 type-h2 text-ink-heading">
        {t('overview.stories')}
      </h2>
      <Link
        to={`/u/${encodeURIComponent(profile.handle)}/stories`}
        aria-label={t('overview.viewStoriesLabel', { count, shown })}
        className="type-label font-semibold text-link underline"
      >
        {t('overview.view', { shown })}
      </Link>
    </div>
  );
}

/**
 * Renders the section, or the empty state when nothing is published.
 *
 * @param props.profile - the profile on the page
 * @returns the section
 */
export function ProfileStories({ profile }: { profile: WriterProfile }) {
  const { t } = usePeopleTranslation();
  if (profile.stories.length === 0) {
    const description = profile.isMe
      ? t('profile.noStoriesMine')
      : t('profile.noStoriesBody', { name: profile.displayName });
    return <EmptyState title={t('profile.noStoriesTitle')} description={description} />;
  }
  // Three covers and the lists box, as drawn; covers are worked out together (S1-E3-13).
  const shown = profile.stories.slice(0, 3);
  const covers = designsForRow(shown);
  return (
    <section aria-labelledby="profile-stories-heading" className="flex min-w-0 flex-col gap-4">
      <StoriesHeading profile={profile} />
      <ul className={placesGrid}>
        {shown.map((story, index) => (
          <StoryPlace
            key={story.slug}
            story={story}
            cover={covers[index] ?? resolveCoverChoice(story)}
          />
        ))}
        <ListsPlace handle={profile.handle} />
      </ul>
    </section>
  );
}
