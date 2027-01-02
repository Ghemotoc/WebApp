/**
 * HomeNewChapter: the sky block under Home's greeting (NEWLOOK-3, board A01 of the website new
 * look: a 140 px cover, "New chapter from inkwolf", the story, the place with its thread line,
 * "Finish chapter 14" as the page's one raspberry button and "Story page" beside it).
 *
 * It shows the story the member read last, the first one the Library lists. When a chapter came
 * out after the member's place was saved, the facts line under the title starts with it in words
 * ("New chapter from inkwolf"), never with a dot; otherwise it starts with "Continue reading". No
 * small label stands above the title (S1-E20-11, board R9-Home). The main
 * button follows the reader (the reading thread, feature 1 of the handover): "Finish chapter 14"
 * part-way through a chapter, "Start chapter 15" once it is read and another follows, else
 * "Continue chapter 14". With nothing in progress the block isn't drawn.
 * Who shows it: MemberHomePage. What it calls: useLibraryOverview (the Library's first answer),
 * continueAddress, StoryCoverArt, DrawnCover and Meter.
 */
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Meter } from '@/components/ui/Meter';
import type { ContinueReadingItem } from '@/features/library/api/library';
import { useLibraryOverview } from '@/features/library/hooks/useLibraryOverview';
import { continueAddress } from '@/features/library/lib/places';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { chapterOfPhrase, chapterPhrase } from '@/lib/chapter-kinds';

import { useHubTranslation } from '../registerHubTranslations';

type Translate = ReturnType<typeof useHubTranslation>['t'];

/** A place this far through a chapter counts as read (the same line as continueAddress). */
const finishedChapterPercent = 95;

/**
 * The main button's words: it follows where the reader is in the chapter.
 *
 * @param item - the story and the reader's place
 * @param t - the hub namespace's translate function
 * @returns "Finish chapter 14", "Start chapter 15" or "Continue chapter 14"
 */
function mainButtonWords(item: ContinueReadingItem, t: Translate): string {
  const { place } = item;
  // Step 1: a chapter read to the end with another after it starts the next one.
  if (place.percent >= finishedChapterPercent && place.nextKindPlace !== null) {
    return chapterPhrase(t, place.nextKindPlace, {
      numbered: 'hub.home.newChapter.start',
      named: 'hub.home.newChapter.startNamed',
    });
  }
  // Step 2: part-way through, the button finishes the chapter; at its very start it continues.
  const keys =
    place.percent > 0
      ? { numbered: 'hub.home.newChapter.finish', named: 'hub.home.newChapter.finishNamed' }
      : { numbered: 'hub.home.newChapter.continue', named: 'hub.home.newChapter.continueNamed' };
  return chapterPhrase(t, place.kindPlace, keys);
}

/**
 * The writer and the chapter, "of N" only once a last chapter is marked (CALM-6).
 *
 * @param item - the story and the reader's place
 * @param t - the hub namespace's translate function
 * @returns for example "inkwolf · chapter 14 of 22"
 */
function placeLine(item: ContinueReadingItem, t: Translate): string {
  return chapterOfPhrase(
    t,
    item.place.kindPlace,
    {
      numberedOf: 'hub.continue.place',
      numbered: 'hub.continue.placeNumberOnly',
      named: 'hub.continue.placeNamed',
    },
    { writer: item.story.writer.displayName },
  );
}

/**
 * The facts line under the title: "New chapter from inkwolf · Ch 14 of 22" when a chapter came
 * out, else "Continue reading · inkwolf · chapter 14 of 22". The first part is in bold and takes
 * the place of the small label that stood above the title (S1-E20-11).
 *
 * @param props.item - the story and the reader's place
 * @param props.hasNewChapter - whether a chapter came out since the place was saved
 * @returns the line
 */
function FactsLine({ item, hasNewChapter }: { item: ContinueReadingItem; hasNewChapter: boolean }) {
  const { t } = useHubTranslation();
  // The bold first words already name the writer of a new chapter, so the place is the short one.
  const first = hasNewChapter
    ? t('hub.home.newChapter.eyebrowNew', { writer: item.story.writer.displayName })
    : t('hub.continue.heading');
  const place = hasNewChapter
    ? chapterOfPhrase(t, item.place.kindPlace, {
        numberedOf: 'hub.home.sideContinue.place',
        numbered: 'hub.home.sideContinue.placeNumberOnly',
        named: 'hub.home.sideContinue.placeNamed',
      })
    : placeLine(item, t);
  return (
    <p className="m-0 wrap-anywhere text-on-card">
      <b className="font-semibold">{first}</b> · {place}
    </p>
  );
}

/**
 * The block's cover, 96 px on phones and 140 px from 640 px. It names nothing itself; the title
 * sits beside it as text.
 *
 * @param item - the story read last
 * @returns the cover in its sized wrapper
 */
function BlockCover({ item }: { item: ContinueReadingItem }) {
  const drawn = (
    <DrawnCover
      title={item.story.title}
      choice={resolveCoverChoice(item.story)}
      size="card"
      isDecorative
      className="w-full"
    />
  );
  // The wrapper holds the width: a drawn cover comes back without StoryCoverArt's className, and
  // on its own it would take the whole row and squeeze the words beside it to nothing.
  return (
    <div className="w-24 shrink-0 sm:w-[140px]">
      <StoryCoverArt story={item.story} drawn={drawn} className="w-full" />
    </div>
  );
}

/**
 * Renders the block, or nothing while the Library loads or has no story in progress.
 *
 * @returns the section or null
 */
export function HomeNewChapter() {
  const { t } = useHubTranslation();
  const { overview } = useLibraryOverview();
  // Step 1: the story read last, and whether a chapter came out since.
  const item = overview?.continueReading[0] ?? null;
  if (item === null) return null;
  const hasNewChapter = overview?.places[item.story.slug]?.hasNewChapter === true;
  const progress = t('hub.home.newChapter.progress', { percent: Math.round(item.place.percent) });
  return (
    <section
      aria-labelledby="home-new-chapter"
      className="flex flex-col gap-6 rounded-card bg-card-sky p-6 text-on-card sm:flex-row sm:items-center sm:p-8"
    >
      <BlockCover item={item} />
      <div className="flex min-w-0 flex-1 flex-col gap-2">
        <h2 id="home-new-chapter" className="m-0 type-title break-words text-on-card">
          {item.story.title}
        </h2>
        <FactsLine item={item} hasNewChapter={hasNewChapter} />
        {/* Step 2: the thread line for the place, with its words beside it (board A01). */}
        <div className="flex max-w-[420px] flex-col gap-2 pt-2 pb-2">
          <Meter label={item.story.title} value={item.place.percent} valueText={progress} />
          <p className="m-0 type-meta text-on-card">{progress}</p>
        </div>
        <div className="flex flex-wrap gap-3">
          <Link
            to={continueAddress(item.story.slug, item.place)}
            className={buttonClassName({ variant: 'primary' })}
          >
            {mainButtonWords(item, t)}
          </Link>
          <Link
            to={`/s/${encodeURIComponent(item.story.slug)}`}
            aria-label={t('hub.home.newChapter.storyPageLabel', { title: item.story.title })}
            className={buttonClassName({ variant: 'secondary' })}
          >
            {t('hub.home.newChapter.storyPage')}
          </Link>
        </div>
      </div>
    </section>
  );
}
