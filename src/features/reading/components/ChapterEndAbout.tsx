/**
 * ChapterEndAbout: About this story at the end of every chapter (bundle WIDE-4; board
 * B18-ReaderWide, "How it acts" point 6; Robert, 27 Nov 2026).
 *
 * One compact box with no cover, after the chapter navigation and before the 728 × 90 advert and
 * the comments, in every reader layout. On the left: the label "About this story", the title (a
 * link to the story page), a two-line blurb, then "15 chapters · 31.4k words so far · Completed"
 * and "Story page" on one line. On the right, behind a hairline: the writer's 40 px picture, the
 * pen name linking to the profile, "Writes mystery and fantasy · 1,284 followers" and Follow
 * (not on the writer's own story). Under 600 px the writer's part stacks below the story's. A
 * classic's author has no account, so a classic shows the story's part only.
 * Who uses it: ChapterEndAboutWhenNear, once the end of the chapter nears the screen.
 * What it calls: useWriterProfile → get_writer_profile() for the categories, useFollow →
 * follow_state() for the follower total, FollowButton, PersonAvatar; the facts come from the
 * story page the reader already holds (get_story_page()).
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { FollowButton } from '@/features/people/components/FollowButton';
import { useFollow } from '@/features/people/hooks/useFollow';
import { useWriterProfile } from '@/features/people/hooks/useWriterProfile';

import type { StoryPageData } from '../api/storyPage';
import { wordsSoFar } from '../lib/storyWords';
import { writerShortLine } from '../lib/writerCategories';
import { useChapterEndAboutTranslation } from '../registerChapterEndAboutTranslations';

/** What the block needs. */
export interface ChapterEndAboutProps {
  /** The story page's facts. */
  story: StoryPageData;
  /** How many chapters readers can open, from the chapter itself. */
  chapterTotal: number;
}

/**
 * "15 chapters · 31.4k words so far · Completed", the numbers in bold, then "Story page".
 *
 * @returns the line and the link
 */
function StoryFacts({ story, chapterTotal }: ChapterEndAboutProps) {
  const { t, i18n } = useTranslation('reading');
  const { t: tAbout } = useChapterEndAboutTranslation();
  // Large numbers are shortened the reader's way ("31.4K", "31,4 K").
  const shortNumber = new Intl.NumberFormat(i18n.language, { notation: 'compact' });
  const words = wordsSoFar(story);
  return (
    <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
      <p className="m-0 max-w-none type-meta text-ink-muted">
        <b className="font-semibold text-ink">{shortNumber.format(chapterTotal)}</b>{' '}
        {t('reader.about.chapters', { count: chapterTotal })}
        {words !== null && (
          <>
            {' · '}
            <b className="font-semibold text-ink">{shortNumber.format(words)}</b>{' '}
            {t('reader.about.words', { count: words })}
          </>
        )}
        {' · '}
        {tAbout(`status.${story.completionStatus}`)}
      </p>
      <Link to={`/s/${story.slug}`} className="hit-target type-meta font-semibold text-link">
        {tAbout('storyPage')}
      </Link>
    </div>
  );
}

/**
 * The writer's part: picture, pen name, "Writes … · 1,284 followers" and Follow.
 *
 * @returns the part, behind a hairline
 */
function WriterPart({ story }: { story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  const writer = story.writer;
  const { profile } = useWriterProfile(writer.handle);
  const follow = useFollow({ kind: 'writer', handle: writer.handle });
  const line = writerShortLine({
    stories: profile?.stories ?? null,
    followers: follow.state?.followerCount ?? null,
    t,
    language: i18n.language,
  });
  return (
    <div className="flex min-w-0 flex-col items-start gap-2 border-t border-hairline pt-4 min-[600px]:border-t-0 min-[600px]:border-l min-[600px]:pt-0 min-[600px]:pl-6">
      <div className="flex min-w-0 items-center gap-3">
        <PersonAvatar name={writer.displayName} handle={writer.handle} size="about" />
        <div className="flex min-w-0 flex-col">
          <Link
            to={`/u/${encodeURIComponent(writer.handle)}`}
            className="hit-target type-label font-semibold break-words text-ink-heading no-underline hover:underline"
          >
            {writer.displayName}
          </Link>
          {line !== null && <p className="m-0 type-meta text-ink-muted">{line}</p>}
        </div>
      </div>
      {!story.isOwner && (
        <FollowButton
          target={{ kind: 'writer', handle: writer.handle }}
          targetLabel={writer.displayName}
        />
      )}
    </div>
  );
}

/**
 * Renders the block.
 *
 * @returns the section
 */
export function ChapterEndAbout({ story, chapterTotal }: ChapterEndAboutProps) {
  const { t } = useTranslation('reading');
  const hasWriter = story.writer.classicAuthor === null;
  return (
    <section
      aria-labelledby="chapter-end-about-title"
      data-testid="chapter-end-about"
      className={`box-surface mt-8 grid gap-x-6 gap-y-4 rounded-card px-6 py-4 ${hasWriter ? 'min-[600px]:grid-cols-[minmax(0,1fr)_240px]' : ''}`}
    >
      <div className="flex min-w-0 flex-col gap-2">
        <h2 id="chapter-end-about-title" className="m-0 type-label font-semibold text-ink-muted">
          {t('reader.about.title')}
        </h2>
        <p className="m-0 font-story type-subheading font-semibold break-words">
          <Link to={`/s/${story.slug}`} className="text-ink-heading no-underline hover:underline">
            {story.title}
          </Link>
        </p>
        {story.blurb !== '' && (
          <p className="m-0 line-clamp-2 max-w-none type-body break-words text-ink-muted">
            {story.blurb}
          </p>
        )}
        <StoryFacts story={story} chapterTotal={chapterTotal} />
      </div>
      {hasWriter && <WriterPart story={story} />}
    </section>
  );
}
