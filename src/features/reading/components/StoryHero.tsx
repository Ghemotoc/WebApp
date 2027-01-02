/**
 * StoryHero: the start of the story page, on the lilac band (story S1-E20-13, board R8-StoryPage
 * of the design review; approved by Robert, 31 Dec 2026).
 *
 * The path ("Read / Mystery / The Salt Mine Choir"), then the cover inside the band, the words and,
 * at the right, what a reader can do (StoryHeroActions). The words: the title alone as the page's
 * h1, the writer with face and link, two lines of facts (StoryFactsLine) and the whole blurb. An
 * anthem says whose it is, a translation who translated it, a book in a series which series
 * (StorySeriesLine, PREMIUM-2a), and a story in several languages offers "Read in" (TRANSLATE-1b).
 * The writer's followers and the Follow button stand once, in the writer's box (StoryWriterCard).
 *
 * In the page's order, and so on a phone and for a keyboard, the buttons come right after the
 * facts and before the blurb: a long blurb never pushes "Start reading" off the first screen, and
 * every width reads in the same order. From 1200 px the buttons stand in a third column of 380 px,
 * the same as the side column under them.
 * Who shows it: StoryPage. What it calls: Breadcrumb, StoryCoverArt, StoryFactsLine,
 * StoryHeroActions, AlsoInLine.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { PageContainer } from '@/components/ui/PageContainer';
import { StorySeriesLine } from '@/features/atlas/components/StorySeriesLine';
import { authorPagePath } from '@/features/authors/lib/authorAddress';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { listAddress, plainList } from '@/features/discovery/lib/listAddresses';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { languageAttributes } from '@/lib/text-direction';

import type { StoryPageData } from '../api/storyPage';

import { AlsoInLine } from './AlsoInLine';
import { AnthemLine } from './AnthemLine';
import { ReadInSwitch } from './ReadInSwitch';
import { StoryFactsLine } from './StoryFactsLine';
import { StoryHeroActions } from './StoryHeroActions';
import { TranslationCredit } from './TranslationCredit';

/**
 * The path above the title: Read, the category, the story.
 *
 * @returns the breadcrumb
 */
function StoryPath({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { categorySlug } = story;
  return (
    <Breadcrumb
      label={t('storyPage.breadcrumb')}
      steps={[
        { label: t('storyPage.breadcrumbDiscover'), to: '/discover' },
        {
          label: t(`categories.${categorySlug}`, { ns: 'writing', defaultValue: categorySlug }),
          to: listAddress(plainList('category', categorySlug)),
        },
        { label: story.title, lang: story.languageCode },
      ]}
    />
  );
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
 * Who wrote it: the face and the name, a link to the profile; for a classic, the author's name, a
 * link to the author's page when there is one (no account, S1-E5-06), and "Translated by Gertrude
 * Bell" (board B21).
 *
 * @returns the line
 */
function WriterLine({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { writer } = story;
  if (writer.classicAuthor !== null) {
    // "Translated from Romanian by Ana Vlad" (TranslationCredit) says it where the story has it.
    const isSaidBelow =
      story.edition?.isOriginal === false && story.edition.translatorName !== null;
    const translator = isSaidBelow ? null : writer.classicAuthor.translatorName;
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
  return (
    <Link
      to={`/u/${encodeURIComponent(writer.handle)}`}
      className="flex min-w-0 items-center gap-3 self-start font-semibold text-link no-underline"
    >
      <PersonAvatar name={writer.displayName} handle={writer.handle} size="small" />
      <span className="min-w-0 wrap-anywhere underline underline-offset-3">
        {writer.displayName}
      </span>
    </Link>
  );
}

/**
 * The cover, inside the band: 160 px wide, 220 px from 1200 px.
 *
 * @returns the cover
 */
function HeroCover({ story }: { story: StoryPageData }) {
  return (
    <div className="w-[160px] max-w-full min-[768px]:row-span-3 min-[1024px]:w-[200px] min-[1200px]:row-span-2 min-[1200px]:w-[220px]">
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
 * The band's columns. One on a phone; from 768 px the cover beside the words, the buttons and the
 * blurb; from 1200 px the buttons in a column of their own. The last row takes the height that is
 * left, so a tall cover never pulls the words apart.
 */
const bandGrid =
  'grid grid-cols-[minmax(0,1fr)] gap-x-10 gap-y-5 min-[768px]:grid-cols-[160px_minmax(0,1fr)] min-[768px]:grid-rows-[auto_auto_1fr] min-[1024px]:grid-cols-[200px_minmax(0,1fr)] min-[1200px]:grid-cols-[220px_minmax(0,1fr)_380px] min-[1200px]:grid-rows-[auto_1fr] min-[1200px]:gap-x-12';

/**
 * The words above the buttons: the title, the writer, the facts and what else the story says about
 * itself.
 *
 * @returns the words, 12 px apart
 */
function HeroWords({ story }: { story: StoryPageData }) {
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <h1 id="story-title" {...languageAttributes(story.languageCode)} className="page-title">
        {story.title}
      </h1>
      <WriterLine story={story} />
      <StoryFactsLine story={story} />
      <AnthemLine story={story} />
      <TranslationCredit story={story} />
      <StorySeriesLine storySlug={story.slug} />
      <ReadInSwitch editions={story.editions} chapterNumber={null} look="field" />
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
    <section aria-labelledby="story-title" className="border-b border-hero-line bg-hero">
      <PageContainer className="flex flex-col gap-6 pt-6 pb-10 min-[1024px]:pb-14">
        <StoryPath story={story} />
        <div className={bandGrid}>
          <HeroCover story={story} />
          <HeroWords story={story} />
          <div className="min-w-0 min-[768px]:max-w-[380px] min-[1200px]:col-start-3 min-[1200px]:row-span-2 min-[1200px]:row-start-1">
            <StoryHeroActions story={story} />
          </div>
          {/* The whole blurb, then the other languages as links (TRANSLATE-1b). */}
          <div className="flex min-w-0 flex-col gap-3 empty:hidden min-[768px]:col-start-2">
            {story.blurb !== '' && (
              <p {...languageAttributes(story.languageCode)} className="m-0 type-lead text-ink">
                {story.blurb}
              </p>
            )}
            <AlsoInLine editions={story.editions} />
          </div>
        </div>
      </PageContainer>
    </section>
  );
}
