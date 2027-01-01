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
 * LANDING-FIX-1b: each landing page has its own hero look (lib/heroLook.ts, HeroLooks.tsx): the
 * Write editor on pink, the Read paper on sky, the Together conversation on yellow and the
 * Classes laptop on Isabelline. ABOUT-3: About us has its wall of story covers on lilac
 * (about/CoverWallHero.tsx, a lazy chunk). S1-E11-92: a product page has its try box in a tinted
 * band (tools/ToolHero.tsx, a lazy chunk). Any other page keeps this open hero. The words side is
 * HeroText.
 * Who shows it: LandingPageView. What it calls: HeroText, the looks in HeroLooks.tsx,
 * useLandingWordsThisMonth, useLandingWritersThisMonth and LandingShowcase.
 */
import { lazy } from 'react';

import type {
  LandingBlock,
  LandingContent,
  LandingLanguage,
  LandingTheme,
} from '@/schemas/landingPages';

import type { LandingExtras } from '../api/landingPages';
import { useLandingWordsThisMonth } from '../hooks/useLandingWordsThisMonth';
import { useLandingWritersThisMonth } from '../hooks/useLandingWritersThisMonth';
import { heroLookOf } from '../lib/heroLook';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

import { FluffHero } from './FluffHero';
import { EditorHero, ReaderHero, TintedHero } from './HeroLooks';
import { HeroText } from './HeroText';
import { LandingShowcase } from './showcase/LandingShowcase';
import { WhoCanReadCard } from './showcase/WhoCanReadCard';
import { SideCardHero } from './SideCardHero';
import { WordsCardHero } from './WordsCardHero';

/**
 * The About us hero (ABOUT-3), loaded only on a page whose hero has the cover wall, so its code
 * and its covers never weigh on the other pages.
 */
const CoverWallHero = lazy(() => import('./about/CoverWallHero'));

/** The product pages' hero with its try box (S1-E11-92), loaded only on those pages. */
const ToolHero = lazy(() => import('./tools/ToolHero'));

/** What the hero needs. */
interface LandingHeroProps {
  hero: LandingBlock | undefined;
  content: LandingContent;
  theme: LandingTheme;
  language: LandingLanguage;
  hasEnded: boolean;
  extras: LandingExtras;
  isPreview: boolean;
  /** The block the hero draws inside itself (lib/heroLook.ts heroPartnerOf), if any. */
  partner: LandingBlock | undefined;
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
 * The open hero of board A10 (contests, campaigns and any page without a look of its own): the
 * words, and beside them the product picture and the live count.
 *
 * @returns the header
 */
function OpenHero(props: LandingHeroProps) {
  return (
    <header
      className={`grid gap-10 lg:grid-cols-[minmax(0,600px)_minmax(0,1fr)] lg:items-center lg:gap-16 ${themeBoxes[props.theme]}`}
    >
      <HeroText {...props} titleSize={titleSizeOf(props.hero)} />
      <HeroAside {...props} />
    </header>
  );
}

/**
 * The tinted band with something beside its words (epic S1-E20): a few words on a white card
 * (Plans), a ball of fluff (Team up with us) or a writer's choice on a white card (Where to post).
 *
 * @param props.look - which of the three stands beside the words
 * @returns the header, or null without a hero
 */
function SideHero({
  look,
  ...props
}: LandingHeroProps & { look: 'words_card' | 'fluff' | 'who_can_read' }) {
  if (props.hero === undefined) return null;
  if (look === 'words_card') return <WordsCardHero {...props} />;
  if (look === 'fluff') return <FluffHero {...props} />;
  const card = <WhoCanReadCard hero={props.hero} language={props.language} />;
  return <SideCardHero {...props} card={card} />;
}

/**
 * Renders the hero in its page's look (LANDING-FIX-1b), or the open hero.
 *
 * @returns the header
 */
export function LandingHero(props: LandingHeroProps) {
  const look = heroLookOf(props.hero);
  if (look === 'editor') return <EditorHero {...props} />;
  if (look === 'reader') return <ReaderHero {...props} />;
  if (look === 'forum' || look === 'class_space') return <TintedHero {...props} look={look} />;
  // Its chunk loads behind LandingPageView's one waiting place (SPEED-2).
  if (look === 'cover_wall') return <CoverWallHero {...props} />;
  if (look === 'tool') return <ToolHero {...props} />;
  if (look === 'words_card' || look === 'fluff' || look === 'who_can_read') {
    return <SideHero {...props} look={look} />;
  }
  return <OpenHero {...props} />;
}
