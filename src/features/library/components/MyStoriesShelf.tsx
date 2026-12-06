/**
 * MyStoriesShelf: "Written by you" on the Library's Shelves tab, the writer's own stories, drafts
 * included (bundle NAV-1; Robert, 6 Nov 2026, 18:40 UTC: "I'd rather see them connected to
 * library"). Redrawn to board C01 of the website new look (approved by Robert on 4 Dec 2026,
 * 19:39 UTC; NEWLOOK-6): a list in words, two columns, not a row of covers.
 *
 * As drawn: the heading in the 28 px heading type with "Open Write" at the top right, then one
 * row per story between hairlines: the title, a meta line with who can read it in bold first
 * ("Public · Ongoing", "Private · Draft") and a chevron; each row is one link to the story's
 * chapters in the writing tools (/write/s/<story>/chapters). Under the list: "Only you see this
 * list. Numbers, notes and every story tool live in Write." The board's chapter counts ("7
 * chapters · chapter 8 in draft") wait for a database read (docs/board-fixes.md). A deleted story
 * (still restorable for 30 days) is left out, as on Write. With no stories the section isn't
 * drawn, as on board C08.
 * Who shows it: LibraryPage (the Shelves tab). What it calls: useMyStories (the writing
 * feature's read of the writer's own stories) and liveOwnStories.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { Notice } from '@/components/ui/Notice';
import type { MyStory } from '@/features/writing/api/stories';
import { useMyStories } from '@/features/writing/hooks/useMyStories';

import { liveOwnStories } from '../lib/ownStories';
import { useLibraryTranslation } from '../registerLibraryTranslations';

/**
 * The story's state in words: "Draft" until the first chapter is published, then Ongoing or
 * Completed (S1-E3-05).
 *
 * @param story - the writer's story
 * @returns the locale key under shelves.mine
 */
function stateKey(story: MyStory): string {
  if (story.firstPublishedAt === null) return 'shelves.mine.draft';
  return `shelves.mine.${story.completionStatus}`;
}

/** One row: the title, then who can read it in bold and the state, then the chevron. */
function MyStoryRow({ story }: { story: MyStory }) {
  const { t } = useLibraryTranslation();
  const { t: tWriting } = useTranslation('writing');
  return (
    <li className="border-b border-hairline">
      <Link
        to={`/write/s/${encodeURIComponent(story.slug)}/chapters`}
        className="flex min-h-14 items-center gap-3 px-1 py-3 text-ink no-underline hover:bg-paper"
      >
        <span className="flex min-w-0 flex-1 flex-col">
          <span className="type-label font-semibold break-words text-ink-heading">
            {story.title}
          </span>
          <span className="type-meta text-ink-muted">
            <b className="font-semibold text-ink">
              {tWriting(`visibility.options.${story.visibility}`)}
            </b>
            {' · '}
            {t(stateKey(story))}
          </span>
        </span>
        <ChevronRightIcon size={16} className="flex-none text-ink-muted" />
      </Link>
    </li>
  );
}

/** The heading with "Open Write" at the top right. */
function WrittenByYouHeading() {
  const { t } = useLibraryTranslation();
  return (
    <div className="flex flex-wrap items-center justify-between gap-x-4 gap-y-1">
      <h2 id="library-mine-heading" className="m-0 type-h2 text-ink-heading">
        {t('shelves.mine.label')}
      </h2>
      <Link
        to="/write"
        className="inline-flex min-h-11 items-center type-body font-semibold text-link underline"
      >
        {t('shelves.mine.openWrite')}
      </Link>
    </div>
  );
}

/**
 * Renders the section.
 *
 * @returns the list, a plain error, or nothing while loading or with no stories
 */
export function MyStoriesShelf() {
  const { t } = useLibraryTranslation();
  const { stories, isKnown, loadFailed } = useMyStories();
  // Step 1: a failed read says so in plain words; nothing shows while it loads.
  if (loadFailed) {
    return (
      <section aria-labelledby="library-mine-heading" className="flex min-w-0 flex-col gap-3">
        <WrittenByYouHeading />
        <Notice tone="error">{t('shelves.mine.loadFailed')}</Notice>
      </section>
    );
  }
  if (!isKnown) return null;
  // Step 2: no stories yet: the section isn't drawn (board C08).
  const live = liveOwnStories(stories);
  if (live.length === 0) return null;
  // Step 3: the stories in words, two columns from 768 px, then who sees the list.
  return (
    <section aria-labelledby="library-mine-heading" className="flex min-w-0 flex-col gap-3">
      <WrittenByYouHeading />
      <ul className="m-0 grid list-none grid-cols-1 gap-x-8 border-t border-hairline p-0 md:grid-cols-2">
        {live.map((story) => (
          <MyStoryRow key={story.slug} story={story} />
        ))}
      </ul>
      <p className="m-0 type-meta text-ink-muted">{t('shelves.mine.footer')}</p>
    </section>
  );
}
