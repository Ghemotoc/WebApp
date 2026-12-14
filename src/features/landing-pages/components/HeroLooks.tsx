/**
 * HeroLooks: each landing page's own hero (bundle LANDING-FIX-1b; doc tab "Layout: one look per
 * page", approved by Robert, 14 Dec 2026, after "the pages looked the same"; boards A10dp to
 * A10gp). lib/heroLook.ts picks the look from the hero's product picture:
 * - EditorHero (Write): on the pink card tint, a narrow text column and the working try-it editor
 *   filling the other two thirds. The page's Try the editor block lives here, so its button words
 *   and its line come from that block.
 * - ReaderHero (Read): on the sky card tint, the words on top and a full-width page of reading
 *   paper with a random classic, Read on, Another one and a Night switch. The page's Read a first
 *   chapter block lives here.
 * - TintedHero (Together, Classes): the words beside the product picture, on the yellow card tint
 *   for the conversation and on Isabelline for the class space, which sits in a laptop frame.
 * A hero whose page has no partner block falls back to its product picture, so a page staff
 * build without one still shows the product.
 * Who shows it: LandingHero. What it calls: HeroText, LandingWriteSketch, FirstChapterPaper and
 * LandingShowcase.
 */
import type { ReactNode } from 'react';

import { LandingWriteSketch } from '@/features/website/components/landing/LandingWriteSketch';
import type { LandingBlock } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';

import { FirstChapterPaper } from './FirstChapterPaper';
import { HeroText, type HeroTextProps } from './HeroText';
import { LandingShowcase } from './showcase/LandingShowcase';

/** What a look needs: the words side's props without the title size, and the partner block. */
export interface HeroLookProps extends Omit<HeroTextProps, 'titleSize'> {
  /** The block the hero draws inside itself (lib/heroLook.ts heroPartnerOf), if any. */
  partner: LandingBlock | undefined;
}

/**
 * The partner block's tool with its name for screen readers and its line under it: the region
 * a visitor can try ("Try the editor").
 *
 * @returns the region
 */
function PartnerRegion({ partner, language, children }: HeroLookProps & { children: ReactNode }) {
  const heading = partner === undefined ? '' : wordsOf(partner, language, 'heading');
  const body = partner === undefined ? '' : wordsOf(partner, language, 'body');
  return (
    <section
      aria-label={heading === '' ? undefined : heading}
      className="flex min-w-0 flex-col gap-3"
    >
      {children}
      {body !== '' && <p className="m-0 type-meta text-ink-muted">{body}</p>}
    </section>
  );
}

/**
 * The product picture alone, for a look whose page has no partner block.
 *
 * @returns the picture, or null without a hero
 */
function PictureOnly({ hero, language }: HeroLookProps) {
  if (hero === undefined) return null;
  return <LandingShowcase hero={hero} language={language} />;
}

/**
 * Write (board A10dp): the try-it editor is the hero.
 *
 * @returns the header
 */
export function EditorHero(props: HeroLookProps) {
  const { partner, language } = props;
  return (
    <header className="grid gap-10 rounded-card bg-card-pink p-6 sm:p-12 lg:grid-cols-[minmax(0,1fr)_minmax(0,2fr)] lg:items-center lg:gap-12">
      <HeroText {...props} titleSize="lg:type-display" />
      {partner === undefined ? (
        <PictureOnly {...props} />
      ) : (
        <PartnerRegion {...props}>
          <LandingWriteSketch button={wordsOf(partner, language, 'button_label')} />
        </PartnerRegion>
      )}
    </header>
  );
}

/**
 * Read (board A10ep): a full-width page of reading paper under the words.
 *
 * @returns the header
 */
export function ReaderHero(props: HeroLookProps) {
  const { partner, language } = props;
  return (
    <header className="flex flex-col gap-10 rounded-card bg-card-sky p-6 sm:p-12">
      <HeroText {...props} titleSize="lg:type-display-2" />
      {partner === undefined ? (
        <PictureOnly {...props} />
      ) : (
        <PartnerRegion {...props}>
          <FirstChapterPaper
            language={language}
            buttonLabel={wordsOf(partner, language, 'button_label')}
            titleTag="p"
            hasNightSwitch
          />
        </PartnerRegion>
      )}
    </header>
  );
}

/** Each tinted look's box (boards A10fp and A10gp). */
const tintedBoxes = {
  forum: 'rounded-card bg-card-yellow p-6 sm:p-12',
  class_space: 'box-surface rounded-card border p-6 sm:p-12',
} as const;

/**
 * The class space in a calm laptop frame (board A10gp): an 8 px rim in the control edge's colour round the screen and a thin
 * base under it, drawn with boxes only, hidden from screen readers (the picture inside carries
 * its own description).
 *
 * @returns the frame
 */
function LaptopFrame({ children }: { children: ReactNode }) {
  return (
    <div className="flex min-w-0 flex-col items-center">
      <div className="w-full rounded-card bg-control-border p-2">{children}</div>
      <span aria-hidden="true" className="block h-3 w-full rounded-b-card bg-control-border" />
    </div>
  );
}

/**
 * Together and Classes (boards A10fp and A10gp): the words beside the product picture.
 *
 * @returns the header
 */
export function TintedHero(props: HeroLookProps & { look: 'forum' | 'class_space' }) {
  const picture = <PictureOnly {...props} />;
  return (
    <header
      className={`grid gap-10 lg:grid-cols-[minmax(0,1fr)_minmax(0,1fr)] lg:items-center lg:gap-12 ${tintedBoxes[props.look]}`}
    >
      <HeroText {...props} titleSize="lg:type-display" />
      {props.look === 'class_space' ? <LaptopFrame>{picture}</LaptopFrame> : picture}
    </header>
  );
}
