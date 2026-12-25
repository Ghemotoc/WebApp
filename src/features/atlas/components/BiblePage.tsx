/**
 * BiblePage: /plan/s/:storySlug/world and …/world/:entryId, a story's world (once called its bible;
 * renamed "Story world" on 2 Nov 2026, ADMIN-2a2; the code keeps the name "bible") in Story Atlas
 * (stories S1-E17-17 and S1-E17-18).
 *
 * The Story Atlas top bar, the heading with "New entry" under it, then the contents (every
 * section and its entries) and beside them the open entry, or a box that says to pick one (user
 * stories bundle 6, story 6.8, board E27). "Manage sections" opens at ?sections=1 (S1-E3-23). "New entry" makes an entry and opens it ready to write
 * (?edit). On a phone the contents are their own screen: an open entry or the form hides them and shows
 * "Sections" to go back. Only the writer sees any of it.
 * For a book in a series (PREMIUM-2b, board E42): "Add from the series" beside New entry, and the
 * filter (Everything in this book, From the series, This book only) with its count line above
 * the contents.
 * Who calls it: src/app/router.tsx (loaded only when a writer opens it). What it calls:
 * useStoryBible → story_bible() and the bible functions; useMyStories for the top bar;
 * SeriesListTools and AddFromSeriesDialog for the series.
 */
import { useState } from 'react';
import { Link, useLocation, useNavigate, useParams, useSearchParams } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { ChevronLeftIcon } from '@/components/icons/ChevronLeftIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { StoryBible } from '../api/bible';
import { isNewItemState, newItemState, useFocusNewItem } from '../hooks/useFocusNewItem';
import { useStoryBible } from '../hooks/useStoryBible';
import { filterBySeries, type SeriesFilter } from '../lib/seriesFilter';
import { writeAddressFor } from '../lib/writeAddress';
import { useSectionName } from '../hooks/useSectionName';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasPageHeading } from './AtlasPageHeading';
import { AtlasFrame } from './AtlasFrame';
import { AddFromSeriesButton } from './AddFromSeriesDialog';
import { AtlasEmptyBox } from './AtlasEmptyBox';
import { BibleContents } from './BibleContents';
import { BibleEntryView } from './BibleEntryView';
import { BibleSectionsManager } from './BibleSectionsManager';
import { SeriesListNote, SeriesListTools } from './SeriesListTools';

/** "Sections": on a phone, the way back from an open entry to the list (board E27). */
function BackToSections({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  return (
    <Link
      to={`/plan/s/${slug}/world`}
      className={buttonClassName({ variant: 'text' }, 'gap-2 self-start lg:hidden')}
    >
      <ChevronLeftIcon size={16} />
      {t('bible.contents.heading')}
    </Link>
  );
}

/** The open entry, or a plain note when it no longer exists. */
function OpenEntry({ slug, bible, entryId }: { slug: string; bible: StoryBible; entryId: string }) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  const changers = useStoryBible(slug);
  const entry = bible.entries.find((candidate) => candidate.id === entryId);
  const { state } = useLocation();
  useFocusNewItem('atlas-bible-entry-title', entry !== undefined && isNewItemState(state));
  if (entry === undefined) return <Notice tone="info">{t('bible.entryNotFound')}</Notice>;
  return (
    <BibleEntryView
      key={entry.id}
      bible={bible}
      entry={entry}
      startsEditing={searchParams.has('edit')}
      save={async (change) => changers.saveEntry(entry.id, change)}
      remove={async () => {
        await changers.removeEntry(entry.id);
        await navigate(`/plan/s/${slug}/world`);
      }}
    />
  );
}

/** Under the contents of a book in a series: what a series entry means (board E42's note). */
function EntriesSeriesNote({ bible }: { bible: StoryBible }) {
  if (bible.series === null || bible.entries.length === 0) return null;
  return <SeriesListNote kind="entries" seriesName={bible.series.name} />;
}

/** What stands beside the contents. */
interface BiblePaneProps {
  slug: string;
  bible: StoryBible;
  entryId: string | undefined;
  /** True at ?sections=1, the address of "Manage sections". */
  isManaging: boolean;
}

/**
 * The right-hand side: the open entry, "Manage sections" at its own address, or a box that says to
 * pick an entry. On a phone the box is left out, because the list stands alone there.
 */
function BiblePane({ slug, bible, entryId, isManaging }: BiblePaneProps) {
  const { t } = useAtlasTranslation();
  const changers = useStoryBible(slug);
  if (entryId === undefined && !isManaging) {
    return (
      <div className="hidden min-w-0 lg:block">
        <AtlasEmptyBox icon="book" title={t('bible.pick')} note={t('bible.pickNote')} />
      </div>
    );
  }
  return (
    <div className="flex min-w-0 flex-col gap-4">
      <BackToSections slug={slug} />
      {entryId !== undefined && <OpenEntry slug={slug} bible={bible} entryId={entryId} />}
      {isManaging && (
        <BibleSectionsManager
          bible={bible}
          addSection={changers.addSection}
          renameSection={changers.renameSection}
          moveSection={changers.moveSection}
          removeSection={changers.removeSection}
        />
      )}
    </div>
  );
}

/** The contents and the right-hand side: the open entry, the form or the box. */
function BibleBody({
  slug,
  bible,
  entryId,
}: {
  slug: string;
  bible: StoryBible;
  entryId: string | undefined;
}) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const changers = useStoryBible(slug);
  const [searchParams] = useSearchParams();
  const bibleAddress = `/plan/s/${slug}/world`;
  // "Manage sections" has its own address, so Back works (S1-E3-23). A story world with no section
  // left has nothing else to show, so the form opens there too.
  const isManaging =
    entryId === undefined && (searchParams.has('sections') || bible.sections.length === 0);
  // Story 6.8: on a phone the sections list is its own screen, so an open entry or the form hides it.
  const contentsClass = entryId === undefined && !isManaging ? 'flex' : 'hidden lg:flex';
  // PREMIUM-2b: in a book of a series the filter narrows the contents' entries.
  const [seriesFilter, setSeriesFilter] = useState<SeriesFilter>('all');
  const shownBible = { ...bible, entries: filterBySeries(bible.entries, seriesFilter) };

  /** "New entry in …": makes one with the default title and opens it for writing. */
  async function createEntry(sectionId: string) {
    const newId = await changers.createEntry(sectionId, t('bible.contents.newEntryName'));
    await navigate(`${bibleAddress}/${newId}?edit`, { state: newItemState });
  }

  return (
    // Board E27: a 240 px list beside the entry; 32 px between them, the scale's step under 40.
    <div className="grid items-start gap-8 lg:grid-cols-[240px_minmax(0,1fr)]">
      {bible.series !== null && (
        // Across the page's width, like the list it filters; on a phone only with the list.
        <div className={`${contentsClass} min-w-0 flex-col lg:col-span-2`}>
          <SeriesListTools
            kind="entries"
            seriesName={bible.series.name}
            items={bible.entries}
            filter={seriesFilter}
            onFilterChange={setSeriesFilter}
          />
        </div>
      )}
      <div className={`${contentsClass} min-w-0 flex-col gap-4`}>
        <BibleContents
          slug={slug}
          bible={shownBible}
          openEntryId={entryId}
          onCreateEntry={createEntry}
        />
        <EntriesSeriesNote bible={bible} />
      </div>
      <BiblePane slug={slug} bible={bible} entryId={entryId} isManaging={isManaging} />
    </div>
  );
}

/**
 * "New entry", the page's one main button (board E27): it makes an entry in the open entry's
 * section, or in the first section, and opens it ready to write. A story with no section has
 * nowhere to put one, so the button waits until a section exists.
 */
function NewEntryButton({
  slug,
  bible,
  entryId,
}: {
  slug: string;
  bible: StoryBible;
  entryId: string | undefined;
}) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const changers = useStoryBible(slug);
  const [failed, setFailed] = useState(false);
  const openEntry = bible.entries.find((candidate) => candidate.id === entryId);
  const sectionId = openEntry?.sectionId ?? bible.sections[0]?.id;
  if (sectionId === undefined) return null;

  /** Makes the entry and opens it, or says plainly that it couldn't. */
  async function create(inSection: string) {
    setFailed(false);
    try {
      const newId = await changers.createEntry(inSection, t('bible.contents.newEntryName'));
      await navigate(`/plan/s/${slug}/world/${newId}?edit`, { state: newItemState });
    } catch {
      setFailed(true);
    }
  }

  return (
    <>
      <Button onClick={() => void create(sectionId)}>
        <ActionIcon name="plus" />
        {t('bible.contents.newEntryName')}
      </Button>
      <div aria-live="polite" className="order-last basis-full">
        {failed && <Notice tone="error">{t('bible.contents.createFailed')}</Notice>}
      </div>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the bible page, a wait or a plain message
 */
export function BiblePage() {
  const { t } = useAtlasTranslation();
  const { storySlug = '', entryId } = useParams();
  // A book of poems or non-fiction calls this section "Notes" (board E38).
  const sectionName = useSectionName(storySlug);
  const { userId, isKnown } = useSession();
  const { bible, loadFailed } = useStoryBible(storySlug);
  const { stories } = useMyStories();
  const story = stories.find((candidate) => candidate.slug === storySlug);

  if (!isKnown) return <PagePlaceholder />;
  return (
    <AtlasFrame
      slug={storySlug}
      writeAddress={writeAddressFor(story)}
      section="bible"
      showsChrome={userId !== null}
    >
      <title>
        {bible ? t('bible.documentTitle', { title: bible.storyTitle }) : t('homeDocumentTitle')}
      </title>
      {userId === null && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {bible === null && <Notice tone="error">{t('notFound')}</Notice>}
      {bible !== undefined && bible !== null && (
        <>
          <AtlasPageHeading
            title={sectionName('bible')}
            action={
              <>
                <NewEntryButton slug={storySlug} bible={bible} entryId={entryId} />
                {bible.series !== null && (
                  <AddFromSeriesButton storySlug={storySlug} kind="entry" />
                )}
              </>
            }
          />
          <BibleBody slug={storySlug} bible={bible} entryId={entryId} />
        </>
      )}
    </AtlasFrame>
  );
}
