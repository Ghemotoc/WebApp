/**
 * LandingHero: the top of a landing page as board A10 of the website new look draws it
 * (NEWLOOK-3d; BOOKS-A10, user story 1.10): a kicker line, the page's one h1 in Literata (its
 * second line in raspberry), the introduction, the main button and a quiet "How it works", and on
 * the right the live count of words written this month in a yellow box.
 * LANDING-CTA (boards A10d to A10g) adds the product picture on the right (LandingShowcase): the
 * editor, the reader, a forum thread or a class space, so the visitor sees the product working.
 * A page with a picture takes the inner landing page's hero size for its title (type-display-2,
 * 56/60) so the long title and the picture share the row. LANDING-FIX-1a: when the title is a
 * finished sentence, the raspberry line is a sentence of its own on its own line.
 *
 * The main button is LandingJoinButton (the visitor's or the member's words); "How it works"
 * jumps to the page's first Steps block. Under the buttons sits the hero's optional note, the
 * words staff write for today's rules (board A10: "Free. From 13 with the age check…"). The live
 * count reads again every minute, is rounded to one decimal ("21.6M") and names how many writers
 * wrote this month ("3,412 writers · updated every minute"); the writer line hides under five.
 * Who shows it: LandingPageView. What it calls: LandingJoinButton, useLandingWordsThisMonth,
 * useLandingWritersThisMonth, LandingPicture and LandingShowcase.
 */
import { buttonClassName } from '@/components/ui/buttonStyles';
import type {
  LandingBlock,
  LandingContent,
  LandingLanguage,
  LandingTheme,
} from '@/schemas/landingPages';

import type { LandingExtras } from '../api/landingPages';
import { useLandingWordsThisMonth } from '../hooks/useLandingWordsThisMonth';
import { useLandingWritersThisMonth } from '../hooks/useLandingWritersThisMonth';
import { wordsOf } from '../lib/blocks';
import { landingBlockAnchor } from '../lib/anchors';
import { isAccentOwnSentence } from '../lib/heroTitle';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

import { LandingJoinButton } from './LandingJoinButton';
import { LandingPicture } from './LandingPicture';
import { LandingShowcase } from './showcase/LandingShowcase';

/** What the hero needs. */
interface LandingHeroProps {
  hero: LandingBlock | undefined;
  content: LandingContent;
  theme: LandingTheme;
  language: LandingLanguage;
  hasEnded: boolean;
  extras: LandingExtras;
  isPreview: boolean;
}

/**
 * Each theme's hero: plum is board A10's open hero on the white page, with no box; the others
 * draw a box in a pill tint and its edge, under the same dark text, which keeps at least 7:1
 * (S1-E11-14 criterion 2).
 */
const themeBoxes: Record<LandingTheme, string> = {
  plum: 'py-6 lg:py-16',
  gold: 'rounded-card border border-(--pill-gold-border) bg-(--pill-gold-bg) p-6 sm:p-12',
  sage: 'rounded-card border border-(--pill-sage-border) bg-(--pill-sage-bg) p-6 sm:p-12',
  sky: 'rounded-card border border-(--pill-sky-border) bg-(--pill-sky-bg) p-6 sm:p-12',
};

/**
 * "How it works": a quiet button-shaped link to the page's first Steps block, when it has one.
 *
 * @returns the link, or null
 */
function HowItWorks({ content }: Pick<LandingHeroProps, 'content'>) {
  const { t } = useLandingPageTranslation();
  const steps = content.blocks.find((block) => block.kind === 'steps');
  if (steps === undefined) return null;
  return (
    <a
      href={`#${landingBlockAnchor(steps)}`}
      className={buttonClassName({ variant: 'secondary', size: 'hero' })}
    >
      {t('hero.howItWorks')}
    </a>
  );
}

/**
 * The writers line under the live count: "3,412 writers · updated every minute" (board A10).
 * Nothing while it loads, fails or has fewer than five writers behind it.
 *
 * @returns the line, or null
 */
function WritersLine({ language, isOn }: { language: LandingLanguage; isOn: boolean }) {
  const { t } = useLandingPageTranslation();
  const writers = useLandingWritersThisMonth(isOn);
  if (writers.data === undefined || writers.data === null) return null;
  return (
    <p className="m-0 type-meta text-on-card">
      {t('hero.writersLine', {
        count: writers.data,
        writers: new Intl.NumberFormat(language).format(writers.data),
        lng: language,
      })}
    </p>
  );
}

/**
 * The live count: board A10's yellow box with "Live count", the rounded total in Literata at the
 * board's figure size, "words written so far this month" and the writers line, centred. Nothing
 * while it loads, fails or has fewer than five writers behind it.
 *
 * @returns the block, or null
 */
function LiveCount({ hero, language, isPreview }: LandingHeroProps) {
  const { t } = useLandingPageTranslation();
  const isOn = hero?.live_count === true && !isPreview;
  const count = useLandingWordsThisMonth(isOn);
  if (!isOn || count.data === undefined || count.data === null) return null;
  // One decimal in the compact form: 21,634,000 reads 21.6M (story 1.10).
  const rounded = new Intl.NumberFormat(language, {
    notation: 'compact',
    maximumFractionDigits: 1,
  }).format(count.data);
  return (
    <div
      className="flex flex-col items-center gap-2 rounded-card bg-card-yellow px-6 py-12 text-center text-on-card lg:px-10 lg:py-14"
      aria-live="polite"
    >
      <p className="eyebrow-type m-0 text-on-card">{t('hero.liveCount')}</p>
      <p className="my-2 font-heading type-display-1 text-on-card lg:type-figure">{rounded}</p>
      <p className="m-0 type-body text-on-card">{t('hero.wordsSoFar')}</p>
      <WritersLine language={language} isOn={isOn} />
    </div>
  );
}

/**
 * The note under the buttons, in the meta type (board A10), when staff wrote one.
 *
 * @returns the note, or null
 */
function HeroNote({ hero, language }: Pick<LandingHeroProps, 'hero' | 'language'>) {
  const note = hero === undefined ? '' : wordsOf(hero, language, 'note');
  if (note === '') return null;
  return <p className="m-0 mt-2 type-meta text-ink-muted">{note}</p>;
}

/**
 * The title's size from 1024 px: a hero with a product picture takes the inner landing page's
 * size (type-display-2), so the long title and the picture share the row (LANDING-CTA).
 *
 * @param hero - the hero block, or undefined
 * @returns the size class
 */
function titleSizeOf(hero: LandingBlock | undefined): string {
  if (hero?.showcase !== undefined) return 'lg:type-display-2';
  return 'lg:type-display-1';
}

/**
 * The hero's right side: the product picture (LANDING-CTA) and the live count (board A10), each
 * only when the hero has it.
 *
 * @returns the column
 */
function HeroAside(props: LandingHeroProps) {
  return (
    <div className="flex min-w-0 flex-col gap-6">
      {props.hero !== undefined && <LandingShowcase hero={props.hero} language={props.language} />}
      <LiveCount {...props} />
    </div>
  );
}

/**
 * Renders the hero: the open hero for plum, a tinted box for the other themes.
 *
 * @returns the header
 */
export function LandingHero(props: LandingHeroProps) {
  const { hero, language, extras, isPreview } = props;
  const kicker = hero === undefined ? '' : wordsOf(hero, language, 'kicker');
  const title = hero === undefined ? '' : wordsOf(hero, language, 'title');
  const accent = hero === undefined ? '' : wordsOf(hero, language, 'title_accent');
  const intro = hero === undefined ? '' : wordsOf(hero, language, 'intro');
  const titleSize = titleSizeOf(hero);
  return (
    <header
      className={`grid gap-10 lg:grid-cols-[minmax(0,600px)_minmax(0,1fr)] lg:items-center lg:gap-16 ${themeBoxes[props.theme]}`}
    >
      <div className="flex min-w-0 flex-col gap-6">
        {kicker !== '' && <p className="eyebrow m-0">{kicker}</p>}
        <h1 className={`m-0 type-title break-words text-ink-heading ${titleSize}`}>
          {title}
          {/* The title's end in raspberry: its own line when it is a sentence of its own
              (LANDING-FIX-1a, finding F7), else on the same line, as the older boards draw it.
              The space keeps the two apart for screen readers either way. */}
          {accent !== '' && (
            <span className={isAccentOwnSentence(title) ? 'block text-link' : 'text-link'}>
              {' '}
              {accent}
            </span>
          )}
        </h1>
        {intro !== '' && <p className="m-0 max-w-[500px] type-lead text-ink">{intro}</p>}
        <div className="flex flex-wrap items-center gap-4">
          <LandingJoinButton hero={hero} language={language} hasEnded={props.hasEnded} />
          <HowItWorks content={props.content} />
        </div>
        <HeroNote hero={hero} language={language} />
        {hero !== undefined && (
          <LandingPicture
            block={hero}
            language={language}
            pictures={extras.pictures}
            isPreview={isPreview}
          />
        )}
      </div>
      <HeroAside {...props} />
    </header>
  );
}
