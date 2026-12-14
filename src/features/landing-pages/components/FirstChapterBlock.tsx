/**
 * FirstChapterBlock: "Read a first chapter now" on a landing page (bundle LANDING-CTA; board
 * A10e): the kicker, the heading and a line of words on the left, and on the right the opening of
 * a first chapter on paper, picked at random among the classics every reader may open, with the
 * link to read the whole chapter and "Another one" for a different story.
 *
 * The passage comes from landing_passage() (the same random, all-ages first chapter the home
 * page's passage panel shows; NEWLOOK-3b), in the page's language, so no account is needed and
 * nothing rated above all ages can appear. While it loads the card says so; when no chapter fits,
 * or the read fails, it says that plainly instead of an empty box. The block's own words come
 * from the CMS (CLAUDE.md rule 4); "Another one" and the states are interface text.
 * Who shows it: LandingBlockView. What it calls: useLandingPassage and wordsOf.
 */
import { buttonClassName } from '@/components/ui/buttonStyles';
import { SplitHeadingWords } from '@/components/ui/SplitHeadingWords';
import type { LandingPassage } from '@/features/website/api/landingPassage';
import { useLandingPassage } from '@/features/website/hooks/useLandingPassage';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

/** What the block needs. */
interface FirstChapterBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/** What the paper card needs. */
interface ChapterCardProps {
  passage: LandingPassage;
  buttonLabel: string;
  onAnother: () => void;
}

/**
 * The chapter's opening on paper, with where it comes from and the two actions.
 *
 * @returns the card
 */
function ChapterCard({ passage, buttonLabel, onAnother }: ChapterCardProps) {
  const { t } = useLandingPageTranslation();
  const chapterPath = `/s/${encodeURIComponent(passage.storySlug)}/${encodeURIComponent(passage.chapterCode)}`;
  return (
    <article
      aria-labelledby="landing-first-chapter-title"
      className="relative flex min-w-0 flex-col gap-4 rounded-card border border-hairline bg-story-paper p-6 lg:p-8"
    >
      {/* The bookmark at the top right, as the home page's passage card draws it. */}
      <span
        aria-hidden="true"
        className="absolute top-0 right-8 h-[43px] w-4 bg-link [clip-path:polygon(0_0,100%_0,100%_100%,50%_calc(100%-7px),0_100%)]"
      />
      <div className="flex flex-col gap-1 pr-12">
        <h3 id="landing-first-chapter-title" className="m-0 type-subheading text-ink-heading">
          {passage.storyTitle}
        </h3>
        <p className="m-0 type-meta text-ink-muted">
          {passage.author} · {passage.chapterTitle}
        </p>
      </div>
      <blockquote className="m-0 font-story type-reading text-story-ink">
        <p className="m-0">{passage.passage}</p>
      </blockquote>
      <div className="flex flex-wrap items-center gap-3 border-t border-hairline pt-4">
        <a
          href={chapterPath}
          aria-label={t('firstChapter.readLabel', {
            label: buttonLabel,
            title: passage.storyTitle,
          })}
          className={buttonClassName()}
        >
          {buttonLabel}
        </a>
        <button
          type="button"
          onClick={onAnother}
          className={buttonClassName({ variant: 'secondary' })}
        >
          {t('firstChapter.another')}
        </button>
      </div>
    </article>
  );
}

/**
 * The right side: the card, or a plain line while it loads or when no chapter fits.
 *
 * @returns the card or the line
 */
function ChapterSide({
  language,
  buttonLabel,
}: {
  language: LandingLanguage;
  buttonLabel: string;
}) {
  const { t } = useLandingPageTranslation();
  const { passage, isLoading, showAnother } = useLandingPassage(language);
  if (passage !== null) {
    return <ChapterCard passage={passage} buttonLabel={buttonLabel} onAnother={showAnother} />;
  }
  return (
    <p
      role="status"
      className="m-0 rounded-card border border-hairline bg-story-paper p-6 text-ink-muted"
    >
      {isLoading ? t('firstChapter.loading') : t('firstChapter.none')}
    </p>
  );
}

/**
 * Renders the block.
 *
 * @returns the section
 */
export function FirstChapterBlock({ block, language }: FirstChapterBlockProps) {
  const kicker = wordsOf(block, language, 'kicker');
  const body = wordsOf(block, language, 'body');
  return (
    <section className="grid items-start gap-8 rounded-card bg-card-sky p-6 text-on-card lg:grid-cols-[5fr_7fr] lg:p-12">
      {/* Step 1: what the block offers, in the CMS's words. */}
      <div className="flex min-w-0 flex-col gap-3">
        {kicker !== '' && <p className="eyebrow-type m-0 text-on-card">{kicker}</p>}
        {/* A heading beside the chapter: at most three words a line (SPLIT-HEADINGS). */}
        <h2 className="m-0 type-h2 text-on-card wrap-anywhere">
          <SplitHeadingWords heading={wordsOf(block, language, 'heading')} />
        </h2>
        {body !== '' && <p className="m-0 type-long text-on-card">{body}</p>}
      </div>
      {/* Step 2: a random first chapter, readable without an account. */}
      <ChapterSide language={language} buttonLabel={wordsOf(block, language, 'button_label')} />
    </section>
  );
}
