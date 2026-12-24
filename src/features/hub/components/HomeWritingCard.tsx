/**
 * HomeWritingCard: the yellow Writing card at the top of Home's side column (NEWLOOK-3, board A01
 * of the website new look: "WRITING", "Under the Lift, chapter 4", "Draft · 1,240 words · 3 readers
 * waiting", a full-width "Keep writing" and "Also in drafts: …" under it; also on the Writers' hub,
 * board A03).
 *
 * It shows the chapter the writer saved last (my_discover_cards()) and opens it in the editor.
 * The writer's other live stories follow as plain links under "Also in drafts", at most two, each
 * with its state in words (scheduled, not published yet, a chapter in draft); a story with every
 * chapter out is no draft, so it isn't named (S1-E3-19). A writer with nothing in progress gets the
 * text kept from the home page's small editor, when there is one (KEEPIT-1), else one line and
 * "Start a story". The button is the plum quiet fill, not raspberry, because the
 * page's one main button is the New chapter block's (one raspberry button a view, NEWLOOK-1a).
 * "Readers waiting" counts readers who finished the story's last live chapter (NEWLOOK-3c); from 1 to
 * 4 it reads "fewer than 5 readers waiting" (S1-E3-07 criterion 2), and with none it is left out.
 * Who shows it: MemberHomePage and WritersHubPage. What it calls: useDiscoverCards, useMyStories,
 * liveOwnStories, useKeptSketch and useReadersWaiting.
 */
import { Fragment } from 'react';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import type { DraftCardData } from '@/features/discovery/api/discoverCards';
import { useDiscoverCards } from '@/features/discovery/hooks/useDiscoverCards';
import { liveOwnStories } from '@/features/library/lib/ownStories';
import { newStoryFromSketchPath } from '@/features/writing/api/keptSketch';
import type { MyStory } from '@/features/writing/api/stories';
import { useKeptSketch } from '@/features/writing/hooks/useKeptSketch';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { chapterPhrase } from '@/lib/chapter-kinds';

import { useReadersWaiting } from '../hooks/useReadersWaiting';
import { useHubTranslation } from '../registerHubTranslations';

type Translate = ReturnType<typeof useHubTranslation>['t'];

/** How many other stories "Also in drafts" names (board A01 names two). */
const alsoLimit = 2;

/**
 * A story's state in words, for "Also in drafts".
 *
 * @param story - one of the writer's stories
 * @param t - the hub namespace's translate function
 * @returns "scheduled", "not published yet" or "a chapter in draft"
 */
function stateWords(story: MyStory, t: Translate): string {
  // A scheduled chapter matters most, then a story nobody can read yet, then a chapter in draft.
  if (story.chapters.some((chapter) => chapter.status === 'scheduled')) {
    return t('hub.home.writing.stateScheduled');
  }
  if (story.firstPublishedAt === null) return t('hub.home.writing.stateDraft');
  return t('hub.home.writing.stateChapterDraft');
}

/**
 * Whether a story has anything in draft: nothing published yet, or a chapter that isn't out.
 *
 * @param story - one of the writer's stories
 * @returns true when "Also in drafts" may name it
 */
function hasDrafts(story: MyStory): boolean {
  if (story.firstPublishedAt === null) return true;
  return story.chapters.some((chapter) => chapter.status !== 'published');
}

/**
 * The card's title: the story and the chapter, "Under the Lift, chapter 4".
 *
 * @param draft - the chapter saved last
 * @param t - the hub namespace's translate function
 * @returns the words
 */
function draftTitle(draft: DraftCardData, t: Translate): string {
  return chapterPhrase(
    t,
    draft.kindPlace,
    { numbered: 'hub.home.writing.title', named: 'hub.home.writing.titleNamed' },
    { story: draft.storyTitle },
  );
}

/**
 * "Draft · 1,240 words · 3 readers waiting": the chapter's words and, when there are any, the
 * readers who finished the story's last chapter.
 *
 * @param props.draft - the chapter saved last
 * @returns the line
 */
function DraftLine({ draft }: { draft: DraftCardData }) {
  const { t, i18n } = useHubTranslation();
  const waiting = useReadersWaiting(draft.storySlug);
  const words = new Intl.NumberFormat(i18n.language).format(draft.wordCount);
  const parts = [t('hub.home.writing.words', { count: draft.wordCount, words })];
  // Only a real count above 0, or the hidden "fewer than 5", adds the readers.
  if (waiting.kind === 'count' && waiting.count > 0) {
    const shown = new Intl.NumberFormat(i18n.language).format(waiting.count);
    parts.push(t('hub.home.writing.readersWaiting', { count: waiting.count, readers: shown }));
  }
  if (waiting.kind === 'fewerThanFive') parts.push(t('hub.home.writing.readersWaitingFew'));
  return <p className="m-0 text-on-card">{parts.join(' · ')}</p>;
}

/**
 * "Also in drafts: Notes for a Winter Choir, scheduled, and Room 12, a chapter in draft."
 *
 * @param props.stories - the other stories, at most two
 * @returns the line, or nothing when there is no other story
 */
function AlsoInDrafts({ stories }: { stories: MyStory[] }) {
  const { t } = useHubTranslation();
  if (stories.length === 0) return null;
  return (
    <p className="m-0 type-meta text-on-card">
      {t('hub.home.writing.also')}{' '}
      {stories.map((story, index) => (
        <Fragment key={story.slug}>
          {index > 0 && ` ${t('hub.home.writing.and')} `}
          <Link
            to={`/write/s/${encodeURIComponent(story.slug)}/chapters`}
            className="font-semibold text-on-card underline"
          >
            {story.title}
          </Link>
          {`, ${stateWords(story, t)}`}
        </Fragment>
      ))}
    </p>
  );
}

/**
 * The card with no chapter in progress: the text kept from the home page's small editor, which
 * becomes chapter 1 of a new story, or a line and "Start a story".
 *
 * @returns the heading, the line and the button
 */
function NothingInProgress() {
  const { t } = useHubTranslation();
  const { sketch } = useKeptSketch();
  const heading = sketch === null || sketch.title === '' ? null : sketch.title;
  return (
    <>
      <h2 id="home-writing" className="m-0 type-subheading break-words text-on-card">
        {sketch === null
          ? t('hub.home.writing.noneHeading')
          : (heading ?? t('hub.home.writing.sketchHeading'))}
      </h2>
      <p className="m-0 text-on-card">
        {t(sketch === null ? 'hub.home.writing.none' : 'hub.home.writing.sketch')}
      </p>
      <Link
        to={sketch === null ? '/write/new' : newStoryFromSketchPath}
        className={buttonClassName({ variant: 'plum' }, 'w-full')}
      >
        {t(sketch === null ? 'hub.home.writing.newStory' : 'hub.home.writing.sketchAction')}
      </Link>
    </>
  );
}

/**
 * Renders the card.
 *
 * @returns the card, or nothing while the writer's stories load
 */
export function HomeWritingCard() {
  const { t } = useHubTranslation();
  const { stories, isKnown } = useMyStories();
  const { cards } = useDiscoverCards();
  if (!isKnown) return null;
  // Step 1: the chapter saved last, and the other live stories for "Also in drafts".
  const draft = cards?.draft ?? null;
  const others = liveOwnStories(stories)
    .filter((story) => story.slug !== draft?.storySlug && hasDrafts(story))
    .slice(0, alsoLimit);
  return (
    <section
      aria-labelledby="home-writing"
      className="flex flex-col gap-3 rounded-card bg-card-yellow p-6 text-on-card"
    >
      <p className="eyebrow-type m-0 text-on-card">{t('hub.home.writing.eyebrow')}</p>
      {draft === null ? (
        // Step 2a: nothing in progress, so the card offers the kept text or a new story.
        <NothingInProgress />
      ) : (
        // Step 2b: the chapter saved last opens the editor.
        <>
          <h2 id="home-writing" className="m-0 type-subheading break-words text-on-card">
            {draftTitle(draft, t)}
          </h2>
          <DraftLine draft={draft} />
          <Link
            to={`/write/s/${encodeURIComponent(draft.storySlug)}/c/${draft.chapterCode}`}
            className={buttonClassName({ variant: 'plum' }, 'w-full')}
          >
            {t('hub.home.writing.keepWriting')}
          </Link>
        </>
      )}
      <AlsoInDrafts stories={others} />
    </section>
  );
}
