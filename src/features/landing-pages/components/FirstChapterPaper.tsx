/**
 * FirstChapterPaper: the opening of a first chapter on reading paper, picked at random among the
 * classics every reader may open, with the link to read the whole chapter and "Another one" (bundle
 * LANDING-CTA, board A10e). LANDING-FIX-1b (board A10ep) draws the same paper full width inside the
 * Read page's hero, with a Night switch the visitor can try: it turns this paper only to the night
 * reading colours, never the page or the visitor's own setting.
 *
 * The passage comes from first_chapter_passage() (S1-E11-113; the home page's guess takes a paragraph
 * from any chapter instead), in the page's language, so no account is needed and
 * nothing rated above all ages can appear. While it loads the paper says so; when no chapter fits,
 * or the read fails, it says that plainly instead of an empty box. "Another one", "Night" and the
 * states are interface text; the button's words come from the CMS.
 * Who shows it: FirstChapterBlock and ReaderHero. What it calls: useLandingPassage.
 */
import { useId, useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { PassageLines } from '@/components/ui/PassageLines';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { LandingPassage } from '@/features/website/api/landingPassage';
import { useLandingPassage } from '@/features/website/hooks/useLandingPassage';
import type { LandingLanguage } from '@/schemas/landingPages';

import { useLandingPageTranslation } from '../registerLandingPageTranslations';

/** What the paper needs. */
interface FirstChapterPaperProps {
  language: LandingLanguage;
  /** The read link's words, from the CMS. */
  buttonLabel: string;
  /** h3 under a block's h2; a plain line inside the hero, whose heading is the page's h1. */
  titleTag: 'h3' | 'p';
  /** True in the Read page's hero: a Night switch for this paper (board A10ep). */
  hasNightSwitch?: boolean;
}

/** What the paper card needs. */
interface ChapterCardProps extends Omit<FirstChapterPaperProps, 'language'> {
  passage: LandingPassage;
  onAnother: () => void;
}

/**
 * The Night switch: a quiet pressed-or-not button with the moon.
 *
 * @returns the button
 */
function NightSwitch({ isNight, onToggle }: { isNight: boolean; onToggle: () => void }) {
  const { t } = useLandingPageTranslation();
  return (
    <button
      type="button"
      aria-pressed={isNight}
      onClick={onToggle}
      className={buttonClassName({ variant: 'secondary', size: 'small' })}
    >
      <ActionIcon name="moon" />
      {t('firstChapter.night')}
    </button>
  );
}

/**
 * The chapter's opening on paper, with where it comes from and the actions.
 *
 * @returns the card
 */
function ChapterCard(props: ChapterCardProps) {
  const { passage, buttonLabel, onAnother, titleTag: TitleTag } = props;
  const { t } = useLandingPageTranslation();
  const titleId = useId();
  const [isNight, setIsNight] = useState(false);
  const chapterPath = `/s/${encodeURIComponent(passage.storySlug)}/${encodeURIComponent(passage.chapterCode)}`;
  return (
    <article
      aria-labelledby={titleId}
      // The switch sets the night colours on this paper only (tokens.css [data-theme='night']).
      data-theme={isNight ? 'night' : undefined}
      className="relative flex min-w-0 flex-col gap-4 rounded-card border border-hairline bg-story-paper p-6 lg:p-8"
    >
      {/* The bookmark at the top right, as the home page's passage card draws it. */}
      <span
        aria-hidden="true"
        className="absolute top-0 right-8 h-[43px] w-4 bg-link [clip-path:polygon(0_0,100%_0,100%_100%,50%_calc(100%-7px),0_100%)]"
      />
      <div className="flex flex-col gap-1 pr-12">
        <TitleTag id={titleId} className="m-0 type-subheading text-ink-heading">
          {passage.storyTitle}
        </TitleTag>
        <p className="m-0 type-meta text-ink-muted">
          {passage.author} · {passage.chapterTitle}
        </p>
      </div>
      <blockquote className="m-0 font-story type-reading text-story-ink">
        <PassageLines passage={passage.passage} />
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
        {props.hasNightSwitch === true && (
          <NightSwitch isNight={isNight} onToggle={() => setIsNight((night) => !night)} />
        )}
      </div>
    </article>
  );
}

/**
 * Renders the paper, or a plain line while it loads or when no chapter fits.
 *
 * @returns the card or the line
 */
export function FirstChapterPaper({ language, ...props }: FirstChapterPaperProps) {
  const { t } = useLandingPageTranslation();
  const { passage, isLoading, showAnother } = useLandingPassage(language, 'opening');
  if (passage !== null) {
    return <ChapterCard {...props} passage={passage} onAnother={showAnother} />;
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
