/**
 * ChapterEndAbout: About this story at the end of every chapter (bundle WIDE-4; boards B02, B05
 * and B18 of the website new look, kit `.about`; NEWLOOK-5b).
 *
 * As drawn: one Isabelline box, 40 px under the chapter navigation, with the story's 96 px cover
 * on the left (72 px on phones), then the story's part: the kicker "About this story", the
 * title (a link to the story page), the blurb, "15 chapters · 41.2k words · **Ongoing**" and the
 * small quiet "Story page". From 1280 px the writer's part sits in a 230 px column behind a
 * hairline: the 40 px picture, the pen name linking to the profile, "Writes fiction · 1,204
 * followers", the writer's headline and Follow (not on the writer's own story). Below 1280 px
 * the writer's part goes under the story's, behind a hairline (the kit's 1024 px reader). A
 * classic's author has no account, so a classic shows the story's part only.
 * Who uses it: ChapterEndAboutWhenNear, once the end of the chapter nears the screen.
 * What it calls: StoryCoverArt and DrawnCover for the cover, useWriterProfile →
 * get_writer_profile() for the categories and headline, useFollow → follow_state() for the
 * follower total, FollowButton, PersonAvatar; the facts come from the story page the reader
 * already holds (get_story_page()).
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { languageNameIn } from '@/lib/language-names';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { FollowButton } from '@/features/people/components/FollowButton';
import { useFollow } from '@/features/people/hooks/useFollow';
import { useWriterProfile } from '@/features/people/hooks/useWriterProfile';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';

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

/** The kit's small quiet button (btn-quiet btn-s). */
const smallQuiet = buttonClassName({ variant: 'secondary', size: 'small' });

/**
 * The meta line's words after the chapter count: in a later language edition that isn't finished,
 * how many chapters are in this language ("4 in English", board B07); then the words so far for a
 * member's story (B02). A classic has no word count (B07).
 *
 * @returns the middle facts, each to be put after a middot
 */
function useMiddleFacts(story: StoryPageData): string[] {
  const { t, i18n } = useTranslation('reading');
  const { t: tAbout } = useChapterEndAboutTranslation();
  const shortNumber = new Intl.NumberFormat(i18n.language, { notation: 'compact' });
  const facts: string[] = [];
  const edition = story.edition;
  if (edition !== null && edition.chaptersHere < edition.chaptersInStory) {
    const language = languageNameIn(story.languageCode, i18n.language);
    facts.push(tAbout('inLanguage', { count: edition.chaptersHere, language }));
  }
  const words = story.writer.classicAuthor === null ? wordsSoFar(story) : null;
  if (words !== null) {
    facts.push(t('storyPage.words', { count: words, value: shortNumber.format(words) }));
  }
  return facts;
}

/**
 * The story's facts and the Story page button (boards B02 and B07): "15 chapters · 36K words ·
 * Ongoing", or for a classic "6 chapters · 4 in English · Classic"; the last word in bold. In a
 * language edition the count is the whole story's chapters.
 *
 * @returns the meta line and the button
 */
function StoryFacts({ story, chapterTotal }: ChapterEndAboutProps) {
  const { t, i18n } = useTranslation('reading');
  const { t: tAbout } = useChapterEndAboutTranslation();
  // Large numbers are shortened the reader's way ("41.2K", "41,2 K").
  const shortNumber = new Intl.NumberFormat(i18n.language, { notation: 'compact' });
  const chapters = story.edition?.chaptersInStory ?? chapterTotal;
  const isClassic = story.writer.classicAuthor !== null;
  const lastWord = isClassic ? tAbout('classic') : tAbout(`status.${story.completionStatus}`);
  const middleFacts = useMiddleFacts(story);
  return (
    <>
      <p className="m-0 max-w-none type-meta text-ink-muted">
        {shortNumber.format(chapters)} {t('reader.about.chapters', { count: chapters })}
        {middleFacts.map((fact) => (
          <span key={fact}>
            {' · '}
            {fact}
          </span>
        ))}
        {' · '}
        <b className="font-semibold text-ink">{lastWord}</b>
      </p>
      <div>
        <Link to={`/s/${story.slug}`} className={smallQuiet}>
          {tAbout('storyPage')}
        </Link>
      </div>
    </>
  );
}

/**
 * The story's cover at 96 px (72 px on phones), for the eye only: the title is beside it.
 *
 * @returns the cover
 */
function AboutCover({ story }: { story: StoryPageData }) {
  return (
    <div aria-hidden="true" className="w-[72px] min-[600px]:w-24">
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
 * The writer's part (kit `.about .wr`): picture, pen name, "Writes fiction · 1,204 followers",
 * the writer's headline and Follow. From 1280 px a 230 px column behind a hairline on its left;
 * below, under the story's part behind a hairline above it.
 *
 * @returns the part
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
  const headline = profile?.headline ?? '';
  return (
    <div className="col-span-full flex min-w-0 flex-col items-start gap-3 border-t border-hairline pt-4 min-[600px]:col-span-1 min-[600px]:col-start-2 min-[1280px]:col-start-3 min-[1280px]:border-t-0 min-[1280px]:border-l min-[1280px]:pt-0 min-[1280px]:pl-6">
      <div className="flex min-w-0 items-center gap-3">
        <PersonAvatar name={writer.displayName} handle={writer.handle} size="about" />
        <div className="flex min-w-0 flex-col">
          <Link
            to={`/u/${encodeURIComponent(writer.handle)}`}
            className="hit-target type-label font-semibold break-words text-ink no-underline hover:underline"
          >
            {writer.displayName}
          </Link>
          {line !== null && <p className="m-0 type-meta text-ink-muted">{line}</p>}
        </div>
      </div>
      {headline !== '' && <p className="m-0 type-body break-words text-ink">{headline}</p>}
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
 * Renders the box.
 *
 * @returns the section
 */
export function ChapterEndAbout({ story, chapterTotal }: ChapterEndAboutProps) {
  const { t } = useTranslation('reading');
  const hasWriter = story.writer.classicAuthor === null;
  return (
    // wrap-anywhere (inherited): a title, blurb or name typed as one long word breaks inside the
    // box, so the reader never scrolls sideways at 320 px (size and fit rules; break test).
    <section
      aria-labelledby="chapter-end-about-title"
      data-testid="chapter-end-about"
      className={`box-surface mt-10 grid grid-cols-[72px_minmax(0,1fr)] items-start wrap-anywhere gap-6 rounded-card p-5 min-[600px]:grid-cols-[96px_minmax(0,1fr)] min-[600px]:p-6 ${hasWriter ? 'min-[1280px]:grid-cols-[96px_minmax(0,1fr)_230px]' : ''}`}
    >
      <AboutCover story={story} />
      <div className="flex min-w-0 flex-col items-start gap-2">
        <h2 id="chapter-end-about-title" className="m-0 eyebrow">
          {t('reader.about.title')}
        </h2>
        <p className="m-0 max-w-full min-w-0 font-story type-heading font-semibold wrap-anywhere">
          <Link to={`/s/${story.slug}`} className="text-ink-heading no-underline hover:underline">
            {story.title}
          </Link>
        </p>
        {story.blurb !== '' && <p className="m-0 type-body break-words text-ink">{story.blurb}</p>}
        <StoryFacts story={story} chapterTotal={chapterTotal} />
      </div>
      {hasWriter && <WriterPart story={story} />}
    </section>
  );
}
