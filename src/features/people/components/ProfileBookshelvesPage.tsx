/**
 * ProfileBookshelvesPage: the "Lists and bookshelves" tab of a profile (board C06; NEWLOOK-6),
 * reached from the profile's tabs and its "2 reading lists" box.
 *
 * Who shows it: the router, at /u/:handle/bookshelves.
 * What it shows, as drawn: the profile's band (ProfileBand) and tabs, then "Reading lists" in words
 * for the public lists too long for a band of ten (ProfileReadingLists), then "Public bookshelves",
 * one coloured band per public bookshelf (PublicBookshelfBand), the one changed last first, with
 * the wide ad after the second band, and a closing line that history and likes are never shown
 * here. Private lists never appear, even on one's own profile: this is the public view. When the
 * profile can't be shown the page says "This profile isn't available", as the profile does.
 * What it calls: useWriterProfile → get_writer_profile(), useProfileBookshelves →
 * profile_bookshelves() (null exactly when the profile isn't shown) and useBookshelfLimits for
 * how many books a bookshelf holds.
 */
import { Fragment } from 'react';
import { useParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import type { ReadingList } from '@/features/library/api/readingLists';
import { useBookshelfLimits } from '@/features/library/hooks/useBookshelfLimits';

import type { WriterProfile } from '../api/writerProfile';
import { useProfileBookshelves } from '../hooks/useProfileActivity';
import { useWriterProfile } from '../hooks/useWriterProfile';
import { usePeopleTranslation } from '../registerPeopleTranslations';

import { ProfileBand } from './ProfileBand';
import { ProfileReadingLists } from './ProfileReadingLists';
import { ProfileTabs } from './ProfileTabs';
import { ProfileUnavailable } from './ProfileUnavailable';
import { PublicBookshelfBand } from './PublicBookshelfBand';

/** The wide ad sits after this many bands (board C06: after the second). */
const bandsBeforeAd = 2;

/**
 * "Public bookshelves" and its bands, the wide ad after the second one.
 *
 * @param props.shelves - the lists that fit on a band
 * @param props.places - how many books a bookshelf holds
 * @returns the section, or null when there is none
 */
function PublicBookshelves({ shelves, places }: { shelves: ReadingList[]; places: number }) {
  const { t } = usePeopleTranslation();
  if (shelves.length === 0) return null;
  return (
    <section aria-labelledby="public-bookshelves" className="flex flex-col gap-8">
      <h2 id="public-bookshelves" className="m-0 type-h2">
        {t('bookshelves.publicHeading')}
      </h2>
      {shelves.map((list, index) => (
        <Fragment key={list.id}>
          <PublicBookshelfBand list={list} places={places} index={index} />
          {/* The wide ad slot (S1-E12-01), the profile's own placement. */}
          {index === bandsBeforeAd - 1 && <PageAdSlot pageKey="profile" position={1} />}
        </Fragment>
      ))}
    </section>
  );
}

/** The reading lists and the bookshelves, or a line saying there is none to show. */
function ListsAndBookshelves({ profile }: { profile: WriterProfile }) {
  const { t } = usePeopleTranslation();
  const { books: places } = useBookshelfLimits();
  const { data: lists, isError } = useProfileBookshelves(profile.handle);
  if (isError) return <Notice tone="error">{t('bookshelves.loadFailed')}</Notice>;
  if (lists === undefined) return null;
  if (lists === null || lists.length === 0) {
    return (
      <p className="m-0 type-body text-ink-muted">
        {t('bookshelves.none', { name: profile.displayName })}
      </p>
    );
  }
  // A list with more books than a bookshelf's places can't stand on a band: it goes in words.
  const longLists = lists.filter((list) => list.storyCount > places);
  const shelves = lists.filter((list) => list.storyCount <= places);
  return (
    <div className="flex flex-col gap-12">
      <ProfileReadingLists lists={longLists} />
      <PublicBookshelves shelves={shelves} places={places} />
      <p className="m-0 type-meta text-ink-muted">{t('bookshelves.note')}</p>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the band, the tabs and the lists, a wait, or "not available"
 */
export function ProfileBookshelvesPage() {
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
      <title>{t('bookshelves.documentTitle', { name: profile.displayName })}</title>
      <ProfileBand profile={profile} />
      {!profile.iBlocked && (
        <>
          <ProfileTabs
            handle={profile.handle}
            storyCount={profile.counts.stories}
            current="lists"
          />
          <PageContainer className="pt-8 pb-12">
            <ListsAndBookshelves profile={profile} />
          </PageContainer>
        </>
      )}
    </div>
  );
}
