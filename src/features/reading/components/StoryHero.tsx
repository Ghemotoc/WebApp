/**
 * StoryHero: the story page's hero band (story S1-E3-05; redrawn to board B01 in NEWLOOK-5a, kit
 * `.shero`), replacing the old StoryHeader's box.
 *
 * A full-width band in the hero fill, 24 px above and 40 below, with three columns from 1200 px
 * (the 260 px cover, the words, the actions; 48 px apart, lined up at the bottom). From 1024 px
 * the cover is 200 px and the actions move under the words; under 1024 px everything stacks. From
 * 1024 px the cover hangs 96 px below the band into the page, over the numbers column (StoryPage
 * leaves that room, kit `.scols .left` padding-top 88 px).
 * The words, in the board's order: the title in the display style (72 px for a short title,
 * smaller as it grows: kit `tlong`, `tlong2`), the writer's row (32 px face, name, "1,204
 * followers" from the first one on, the 36 px Follow), then the facts in one line
 * (StoryFactsLine; S1-E20-02, board R4-SmallNumbers). A translated classic says who
 * translated it, a book in a series says so (StorySeriesLine, PREMIUM-2a) and a story in several
 * languages offers "Read in" (TRANSLATE-1b), under the writer's row.
 * Who shows it: StoryPage. What it calls: StoryCoverArt, StoryFactsLine, StoryHeroActions,
 * useFollow (the writer's follower count), FollowButton.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { PageContainer } from '@/components/ui/PageContainer';
import { StorySeriesLine } from '@/features/atlas/components/StorySeriesLine';
import { authorPagePath } from '@/features/authors/lib/authorAddress';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { FollowButton } from '@/features/people/components/FollowButton';
import { useFollow } from '@/features/people/hooks/useFollow';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { hasSome } from '@/lib/publicCounts';
import { languageAttributes } from '@/lib/text-direction';

import type { StoryPageData } from '../api/storyPage';

import { AnthemLine } from './AnthemLine';
import { ReadInSwitch } from './ReadInSwitch';
import { StoryFactsLine } from './StoryFactsLine';
import { StoryHeroActions } from './StoryHeroActions';
import { TranslationCredit } from './StoryLanguageNote';

/** Up to this many characters a title takes the biggest size (kit `.d-1`). */
const SHORT_TITLE_LENGTH = 30;

/** Up to this many it takes the next size down (kit `.tlong`); longer ones `.tlong2`. */
const MEDIUM_TITLE_LENGTH = 60;

/**
 * The title's type classes, by its length and the screen's width.
 *
 * @param title - the story's title
 * @returns the classes
 */
function titleTypeClasses(title: string): string {
  if (title.length <= SHORT_TITLE_LENGTH) {
    return 'type-title min-[600px]:type-display min-[1024px]:type-display-2 min-[1200px]:type-display-1';
  }
  if (title.length <= MEDIUM_TITLE_LENGTH) {
    return 'type-title min-[600px]:type-display min-[1200px]:type-display-2';
  }
  return 'type-title min-[1200px]:type-display';
}

/**
 * A classic author's name: a link to the author's page, or plain text without one (S1-E5-17).
 *
 * @returns the name
 */
function ClassicAuthorName({ name, pageSlug }: { name: string; pageSlug?: string | null }) {
  if (pageSlug == null)
    return <span className="min-w-0 font-semibold wrap-anywhere text-ink">{name}</span>;
  return (
    <Link
      to={authorPagePath(pageSlug)}
      className="hit-target min-w-0 font-semibold wrap-anywhere text-ink underline underline-offset-3"
    >
      {name}
    </Link>
  );
}

/**
 * The writer's row (kit `.shero .who`): face, name, followers and Follow; for a classic, the
 * author's name, a link to the author's page when there is one (no account, S1-E5-06), and
 * "Translated by Gertrude Bell" (board B21).
 *
 * @returns the row
 */
function WriterRow({ story }: { story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  const { writer } = story;
  const follow = useFollow({ kind: 'writer', handle: writer.handle });
  // A classic: the author's name, plain, and the translator in the meta type (board B21).
  if (writer.classicAuthor !== null) {
    const translator = writer.classicAuthor.translatorName;
    return (
      <p className="m-0 flex flex-wrap items-baseline gap-x-3 gap-y-1">
        <ClassicAuthorName name={writer.displayName} pageSlug={writer.classicAuthor.pageSlug} />
        {translator !== null && (
          <span className="type-meta text-ink-muted">
            {t('storyPage.classicTranslatedBy', { name: translator })}
          </span>
        )}
      </p>
    );
  }
  const followers = follow.state?.followerCount ?? null;
  return (
    <div className="flex flex-wrap items-center gap-3">
      <Link
        to={`/u/${encodeURIComponent(writer.handle)}`}
        className="flex items-center gap-3 font-semibold text-ink no-underline hover:underline"
      >
        <PersonAvatar name={writer.displayName} handle={writer.handle} size="small" />
        {writer.displayName}
      </Link>
      {hasSome(followers) && (
        <span className="type-meta text-ink-muted">
          {t('storyPage.writerFollowers', {
            count: followers,
            value: new Intl.NumberFormat(i18n.language).format(followers),
          })}
        </span>
      )}
      {!story.isOwner && (
        <FollowButton
          target={{ kind: 'writer', handle: writer.handle }}
          targetLabel={writer.displayName}
          size="small"
        />
      )}
    </div>
  );
}

/**
 * The cover, 260 px from 1200 px, hanging 96 px below the band from 1024 px.
 *
 * @returns the cover
 */
function HeroCover({ story }: { story: StoryPageData }) {
  return (
    <div className="relative z-10 w-[160px] max-w-full min-[1024px]:row-span-2 min-[1024px]:-mb-24 min-[1024px]:w-[200px] min-[1024px]:self-end min-[1200px]:row-span-1 min-[1200px]:w-[260px]">
      <StoryCoverArt
        story={story}
        className="w-full"
        drawn={
          <DrawnCover
            title={story.title}
            penName={story.writer.displayName}
            choice={resolveCoverChoice(story)}
            size="card"
            isDecorative
            className="w-full"
          />
        }
      />
    </div>
  );
}

/**
 * Renders the band.
 *
 * @returns the hero section
 */
export function StoryHero({ story }: { story: StoryPageData }) {
  return (
    <section aria-labelledby="story-title" className="bg-hero">
      <PageContainer className="grid items-end gap-6 pt-6 pb-10 min-[1024px]:grid-cols-[200px_minmax(0,1fr)] min-[1024px]:gap-x-10 min-[1200px]:grid-cols-[260px_minmax(0,1fr)_auto] min-[1200px]:gap-12">
        <HeroCover story={story} />
        {/* The words, 16 px apart: the title, the writer's row, the facts. */}
        <div className="flex min-w-0 flex-col gap-4">
          <h1
            id="story-title"
            {...languageAttributes(story.languageCode)}
            className={`m-0 min-w-0 break-words text-ink-heading ${titleTypeClasses(story.title)}`}
          >
            {story.title}
          </h1>
          <WriterRow story={story} />
          <StoryFactsLine story={story} />
          <AnthemLine story={story} />
          <TranslationCredit story={story} />
          <StorySeriesLine storySlug={story.slug} />
          <ReadInSwitch editions={story.editions} chapterNumber={null} look="field" />
        </div>
        <StoryHeroActions story={story} />
      </PageContainer>
    </section>
  );
}
