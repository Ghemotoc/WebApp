/**
 * HomeWritingCard: the yellow Writing card at the top of Home's side column (NEWLOOK-3, board A01
 * of the website new look: "WRITING", "Under the Lift, chapter 4", "Draft · 1,240 words", a
 * full-width "Keep writing" and "Also in drafts: …" under it).
 *
 * It shows the chapter the writer saved last (my_discover_cards()) and opens it in the editor.
 * The writer's other live stories follow as plain links under "Also in drafts", at most two, each
 * with its state in words (Scheduled, Draft, Private and so on). A writer with nothing in progress
 * gets one line and "Start a story". The button is the plum quiet fill, not raspberry, because the
 * page's one main button is the New chapter block's (one raspberry button a view, NEWLOOK-1a).
 * Who shows it: MemberHomePage. What it calls: useDiscoverCards, useMyStories and liveOwnStories.
 */
import { Fragment } from 'react';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import type { DraftCardData } from '@/features/discovery/api/discoverCards';
import { useDiscoverCards } from '@/features/discovery/hooks/useDiscoverCards';
import { liveOwnStories } from '@/features/library/lib/ownStories';
import type { MyStory } from '@/features/writing/api/stories';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { chapterPhrase } from '@/lib/chapter-kinds';

import { useHubTranslation } from '../registerHubTranslations';

type Translate = ReturnType<typeof useHubTranslation>['t'];

/** How many other stories "Also in drafts" names (board A01 names two). */
const alsoLimit = 2;

/**
 * A story's state in words, for "Also in drafts".
 *
 * @param story - one of the writer's stories
 * @param t - the hub namespace's translate function
 * @returns "scheduled", "draft" or who can read it
 */
function stateWords(story: MyStory, t: Translate): string {
  // A scheduled chapter matters most, then a story nobody can read yet, then its visibility.
  if (story.chapters.some((chapter) => chapter.status === 'scheduled')) {
    return t('hub.home.writing.stateScheduled');
  }
  if (story.firstPublishedAt === null) return t('hub.home.writing.stateDraft');
  return t(`hub.home.writing.state.${story.visibility}`);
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
 * "Also in drafts: Notes for a Winter Choir, scheduled, and Room 12, private."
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
 * Renders the card.
 *
 * @returns the card, or nothing while the writer's stories load
 */
export function HomeWritingCard() {
  const { t, i18n } = useHubTranslation();
  const { stories, isKnown } = useMyStories();
  const { cards } = useDiscoverCards();
  if (!isKnown) return null;
  // Step 1: the chapter saved last, and the other live stories for "Also in drafts".
  const draft = cards?.draft ?? null;
  const others = liveOwnStories(stories)
    .filter((story) => story.slug !== draft?.storySlug)
    .slice(0, alsoLimit);
  const words = new Intl.NumberFormat(i18n.language).format(draft === null ? 0 : draft.wordCount);
  return (
    <section
      aria-labelledby="home-writing"
      className="flex flex-col gap-3 rounded-card bg-card-yellow p-6 text-on-card"
    >
      <p className="eyebrow-type m-0 text-on-card">{t('hub.home.writing.eyebrow')}</p>
      {draft === null ? (
        // Step 2a: nothing in progress, so the card offers a new story.
        <>
          <h2 id="home-writing" className="m-0 type-subheading break-words text-on-card">
            {t('hub.home.writing.noneHeading')}
          </h2>
          <p className="m-0 text-on-card">{t('hub.home.writing.none')}</p>
          <Link to="/write/new" className={buttonClassName({ variant: 'plum' }, 'w-full')}>
            {t('hub.home.writing.newStory')}
          </Link>
        </>
      ) : (
        // Step 2b: the chapter saved last opens the editor.
        <>
          <h2 id="home-writing" className="m-0 type-subheading break-words text-on-card">
            {draftTitle(draft, t)}
          </h2>
          <p className="m-0 text-on-card">
            {t('hub.home.writing.words', { count: draft.wordCount, words })}
          </p>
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
