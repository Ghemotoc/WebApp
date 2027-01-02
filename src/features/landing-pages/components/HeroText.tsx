/**
 * HeroText: the words side of every landing page hero (NEWLOOK-3d; BOOKS-A10; LANDING-CTA;
 * split out of LandingHero in LANDING-FIX-1b so each page's own hero look can share it): the
 * optional kicker, the page's one h1 (its second line in raspberry), the introduction, the facts
 * a head teacher needs (Classes, board A10gp), the main button and a quiet "How it works", the
 * note under the buttons and an uploaded picture.
 *
 * The main button is LandingJoinButton (the visitor's or the member's words); "How it works"
 * jumps to the page's first Steps block. LANDING-FIX-1a: when the title is a finished sentence,
 * the raspberry line is a sentence of its own on its own line.
 * Who shows it: LandingHero and the looks in HeroLooks.tsx. What it calls: LandingJoinButton,
 * LandingPicture, parseFacts and isAccentOwnSentence.
 */
import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { LandingBlock, LandingContent, LandingLanguage } from '@/schemas/landingPages';

import type { LandingExtras } from '../api/landingPages';
import { landingBlockAnchor } from '../lib/anchors';
import { wordsOf } from '../lib/blocks';
import { isAccentOwnSentence } from '../lib/heroTitle';
import { parseFacts } from '../lib/signatureLines';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

import { LandingJoinButton } from './LandingJoinButton';
import { LandingPicture } from './LandingPicture';

/** What the words side needs. */
export interface HeroTextProps {
  hero: LandingBlock | undefined;
  content: LandingContent;
  language: LandingLanguage;
  hasEnded: boolean;
  extras: LandingExtras;
  isPreview: boolean;
  /** The title's size class from 1024 px, which each look picks for its column. */
  titleSize: string;
}

/** The hero facts' icons in order (board A10gp: price, data in the EU, no ads). */
const factIcons: readonly ActionIconName[] = ['school', 'lock', 'shield', 'check'];

/**
 * "How it works": a quiet button-shaped link to the page's first Steps block, when it has one.
 *
 * @returns the link, or null
 */
function HowItWorks({ content }: Pick<HeroTextProps, 'content'>) {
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
 * The facts beside the title (LANDING-FIX-1b, board A10gp), one a line with its icon.
 *
 * @returns the list, or null when the hero has none
 */
function HeroFacts({ hero, language }: Pick<HeroTextProps, 'hero' | 'language'>) {
  const facts = parseFacts(hero === undefined ? '' : wordsOf(hero, language, 'facts'));
  if (facts.length === 0) return null;
  return (
    <ul className="m-0 flex list-none flex-col gap-3 p-0">
      {facts.map((fact, position) => (
        <li key={`${String(position)}-${fact.rest}`} className="flex items-start gap-3">
          <ActionIcon
            name={factIcons[position % factIcons.length] ?? 'check'}
            size={20}
            className="mt-1 shrink-0 text-ink-heading"
          />
          <span className="type-body text-ink">
            {fact.start !== '' && <b className="font-semibold text-ink-heading">{fact.start} </b>}
            {fact.rest}
          </span>
        </li>
      ))}
    </ul>
  );
}

/**
 * The note under the buttons, in the meta type (board A10), when staff wrote one.
 *
 * @returns the note, or null
 */
function HeroNote({ hero, language }: Pick<HeroTextProps, 'hero' | 'language'>) {
  const note = hero === undefined ? '' : wordsOf(hero, language, 'note');
  if (note === '') return null;
  return <p className="m-0 mt-2 type-meta text-ink-muted">{note}</p>;
}

/**
 * The h1: the title, then its raspberry line, on its own line when it is a sentence of its own
 * (LANDING-FIX-1a, finding F7), else on the same line, as the older boards draw it. The raspberry
 * words are italic (S1-E20-29).
 *
 * @returns the heading
 */
export function HeroTitle({
  hero,
  language,
  titleSize,
}: Pick<HeroTextProps, 'hero' | 'language' | 'titleSize'>) {
  const title = hero === undefined ? '' : wordsOf(hero, language, 'title');
  const accent = hero === undefined ? '' : wordsOf(hero, language, 'title_accent');
  // The wider italic letters would break the word "emaranhada" on a phone of 320 px.
  const size = accent === '' ? 'type-title' : 'headline-with-accent type-h2 min-[360px]:type-title';
  return (
    <h1 className={`m-0 break-words text-ink-heading ${size} ${titleSize}`}>
      {title}
      {/* The space keeps the two apart for screen readers either way. */}
      {accent !== '' && (
        <span className={isAccentOwnSentence(title) ? 'block headline-accent' : 'headline-accent'}>
          {' '}
          {accent}
        </span>
      )}
    </h1>
  );
}

/**
 * Renders the words side.
 *
 * @returns the column
 */
export function HeroText(props: HeroTextProps) {
  const { hero, language } = props;
  const kicker = hero === undefined ? '' : wordsOf(hero, language, 'kicker');
  const intro = hero === undefined ? '' : wordsOf(hero, language, 'intro');
  return (
    <div className="flex min-w-0 flex-col gap-6">
      {kicker !== '' && <p className="eyebrow m-0">{kicker}</p>}
      <HeroTitle hero={hero} language={language} titleSize={props.titleSize} />
      {intro !== '' && <p className="m-0 max-w-[500px] type-lead text-ink">{intro}</p>}
      <HeroFacts hero={hero} language={language} />
      <div className="flex flex-wrap items-center gap-4">
        <LandingJoinButton hero={hero} language={language} hasEnded={props.hasEnded} />
        <HowItWorks content={props.content} />
      </div>
      <HeroNote hero={hero} language={language} />
      {hero !== undefined && (
        <LandingPicture
          block={hero}
          language={language}
          pictures={props.extras.pictures}
          isPreview={props.isPreview}
        />
      )}
    </div>
  );
}
