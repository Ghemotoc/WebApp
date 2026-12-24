/**
 * BuilderBlocks: the page builder's five blocks as visitors see them (story S1-E11-34; bundle
 * CMS-2b): picture and text, cards, steps, a quote and a call to action. Since NEWLOOK-3d (board
 * A10 of the website new look) the steps sit in one lilac box, centred, each under a big numbered
 * circle; cards are Isabelline boxes; a quote is the sky block in the reading font; the call to
 * action is a box, with the live offer line above its button when the block asks for it
 * (offer_line, LANDING-FIX-1a). The Steps block carries the id the hero's "How it works" jumps to.
 * LANDING-CTA (boards A10d to A10g, kit `.lpquote`): a quote with a note sits on a paper card
 * with the raspberry bookmark, and the note beside it on the sky block. S1-E11-92: three steps are
 * drawn by ThreadSteps, the home page's own part; any other number keeps the row of circles.
 *
 * Every block is real HTML with an h2, like the other blocks (one heading order). Long text is the
 * CMS's safe Markdown subset (CmsMarkdown); card and step words are plain text. A call to action
 * links only to one of our pages or an https address, which the database checks before publishing.
 * Who shows it: LandingBlockView. What it calls: CmsMarkdown, LandingPicture and buttonClassName.
 */
import type { ReactNode } from 'react';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { OfferClosingLine } from '@/features/join-prompt/components/OfferClosingLine';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { ThreadSteps } from '@/features/website/components/landing/ThreadSteps';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { cn } from '@/lib/utils';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';
import { safeLandingLink } from '@/schemas/landingPages';

import type { LandingExtras } from '../api/landingPages';
import { wordsOf } from '../lib/blocks';
import { landingBlockAnchor } from '../lib/anchors';
import { entriesOf } from '../lib/entries';

import { LandingPicture } from './LandingPicture';

/** What a builder block needs. */
interface BuilderBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
  extras: LandingExtras;
  isPreview?: boolean;
  /** The page's main button, drawn under the steps as board A10 does; cards don't show it. */
  joinButton?: ReactNode;
}

/**
 * A block's heading, the h2 every block but the hero uses.
 *
 * @returns the heading
 */
function BlockHeading({ block, language }: BuilderBlockProps) {
  return <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>;
}

/**
 * Picture and text: the picture beside the words on a wide screen, above them on a phone.
 *
 * @returns the section
 */
function PictureText(props: BuilderBlockProps) {
  const { block, language } = props;
  return (
    <section className="grid items-center gap-4 md:grid-cols-2">
      <LandingPicture
        block={block}
        language={language}
        pictures={props.extras.pictures}
        isPreview={props.isPreview}
      />
      <div className="flex min-w-0 flex-col gap-3">
        <BlockHeading {...props} />
        <CmsMarkdown markdown={wordsOf(block, language, 'body')} language={language} />
      </div>
    </section>
  );
}

/**
 * The top of one step (board A10 of the website new look, kit .steps3): a 56 px round mark in the
 * selected fill with the step's number in Literata. The list is an ordered list, so the number is
 * there for screen readers already and the mark is decoration only.
 *
 * @param props.position - the step's place, from 0
 * @returns the mark
 */
function StepNumber({ position }: { position: number }) {
  return (
    <span
      aria-hidden="true"
      className="inline-flex size-14 shrink-0 items-center justify-center rounded-full bg-chip-on font-heading type-heading text-chip-on-text"
    >
      {position + 1}
    </span>
  );
}

/**
 * Cards in a row (one column on a phone), or numbered steps in order.
 *
 * @returns the section
 */
function Entries(props: BuilderBlockProps) {
  const { block, language } = props;
  const entries = entriesOf(block, language);
  // Steps have an order, so they are a numbered list; cards sit side by side. Both share the
  // row: steps three across from 1024 px, as the board draws them. Steps sit in one lilac box,
  // centred (kit .steps3), with the page's main button under them; cards keep a box each.
  const isSteps = block.kind === 'steps';
  const ListTag = isSteps ? 'ol' : 'ul';
  const itemBox = isSteps ? 'items-center text-center' : 'box-surface rounded-card border p-6';
  return (
    <section
      id={isSteps ? landingBlockAnchor(block) : undefined}
      className={cn(
        'flex scroll-mt-24 flex-col gap-8',
        isSteps && 'gap-10 rounded-card bg-tint px-6 py-8 text-center lg:px-16 lg:py-14',
      )}
    >
      {isSteps ? (
        <h2 className="m-0 type-h2 text-ink-heading lg:type-display">
          {wordsOf(block, language, 'heading')}
        </h2>
      ) : (
        <BlockHeading {...props} />
      )}
      <ListTag className="m-0 grid list-none gap-8 p-0 sm:grid-cols-2 lg:grid-cols-[repeat(auto-fit,minmax(200px,1fr))]">
        {entries.map((entry, position) => (
          <li
            key={`${String(position)}-${entry.title}`}
            className={cn('flex min-w-0 flex-col gap-3', itemBox)}
          >
            {isSteps && <StepNumber position={position} />}
            <div className="flex min-w-0 flex-col gap-1">
              <h3 className="m-0 type-heading text-ink-heading wrap-anywhere">{entry.title}</h3>
              <p className="m-0 type-body text-ink-muted wrap-anywhere">{entry.body}</p>
            </div>
          </li>
        ))}
      </ListTag>
      {isSteps && props.joinButton != null && (
        <div className="flex justify-center">{props.joinButton}</div>
      )}
    </section>
  );
}

/**
 * The quote and who said it, inside a figure.
 *
 * @param props.isOnPaper - true when the quote sits on its paper card (a quote with a note)
 * @returns the quote's words and source
 */
function QuoteWords({ block, language, isOnPaper }: BuilderBlockProps & { isOnPaper: boolean }) {
  const source = wordsOf(block, language, 'source');
  const textColour = isOnPaper ? 'text-ink-heading' : 'text-on-card';
  return (
    <>
      <blockquote className={cn('m-0 font-story type-title', textColour)}>
        <p className="m-0 wrap-anywhere">{wordsOf(block, language, 'quote')}</p>
      </blockquote>
      {source !== '' && <figcaption className={cn('type-meta', textColour)}>{source}</figcaption>}
    </>
  );
}

/**
 * A quote and, when given, who said it. With a note (LANDING-CTA) the quote sits on a paper card
 * with the raspberry bookmark and the note reads beside it, below it on a phone.
 *
 * @returns the figure, or the sky block holding the figure and its note
 */
function Quote(props: BuilderBlockProps) {
  const note = wordsOf(props.block, props.language, 'note');
  if (note === '') {
    return (
      <figure className="m-0 flex flex-col gap-3 rounded-card bg-card-sky p-6 text-on-card lg:p-10">
        <QuoteWords {...props} isOnPaper={false} />
      </figure>
    );
  }
  return (
    <div className="grid items-center gap-8 rounded-card bg-card-sky p-6 text-on-card lg:grid-cols-[minmax(0,1fr)_360px] lg:px-14 lg:py-12">
      <figure className="relative m-0 flex flex-col gap-3 rounded-card border border-hairline bg-story-paper p-6 pr-12 lg:p-10 lg:pr-16">
        {/* The bookmark on the card's top edge, as the home page's passage card draws it. */}
        <span
          aria-hidden="true"
          className="absolute top-0 right-8 h-[43px] w-4 bg-link [clip-path:polygon(0_0,100%_0,100%_100%,50%_calc(100%-7px),0_100%)]"
        />
        <QuoteWords {...props} isOnPaper />
      </figure>
      <p className="m-0 type-lead text-on-card">{note}</p>
    </div>
  );
}

/**
 * A call to action: a heading, a line of words and one button-styled link, one under the other.
 * On the About us page (data-about-page, set by LandingPageView) the button sits at the box's
 * right edge from 600 px, level with the middle of the words (ABOUT-5c; Robert, 22 Dec 2026,
 * 20:41 UTC); other pages keep it under the words.
 *
 * @returns the section
 */
function CallToAction(props: BuilderBlockProps) {
  const { block, language } = props;
  const body = wordsOf(block, language, 'body');
  // On the Romanian page the button opens the Romanian page ("/ro/contact"; S1-E11-86).
  const linkTo = useWebsiteLink();
  return (
    <section className="box-surface flex flex-col items-start gap-3 rounded-card border p-6 min-[600px]:group-data-about-page/landing:flex-row min-[600px]:group-data-about-page/landing:items-center min-[600px]:group-data-about-page/landing:justify-between min-[600px]:group-data-about-page/landing:gap-6 lg:p-10">
      <div className="flex min-w-0 flex-col items-start gap-3">
        <BlockHeading {...props} />
        {body !== '' && <p className="m-0 text-ink-muted">{body}</p>}
        {/* The live offer line above the button, for visitors, when staff ticked it (LANDING-FIX-1a). */}
        {block.offer_line === true && <OfferClosingLine language={language} />}
      </div>
      <a
        href={linkTo(safeLandingLink(block.link))}
        className={buttonClassName({ variant: 'primary' })}
      >
        {wordsOf(block, language, 'button_label')}
      </a>
    </section>
  );
}

/** Three steps make the band the home page has; the thread is drawn for three. */
const threadStepCount = 3;

/**
 * Three steps on the red thread, the same part as on the home page (S1-E11-92: one shared part
 * for every page), with the page's main button under them.
 *
 * @returns the band
 */
function ThreadedSteps({ block, language, joinButton }: BuilderBlockProps) {
  return (
    <ThreadSteps
      anchor={landingBlockAnchor(block)}
      heading={wordsOf(block, language, 'heading')}
      steps={entriesOf(block, language)}
    >
      {joinButton}
    </ThreadSteps>
  );
}

/**
 * Renders one of the page builder's blocks by its kind.
 *
 * @returns the block
 */
export function BuilderBlockView(props: BuilderBlockProps) {
  if (props.block.kind === 'picture_text') return <PictureText {...props} />;
  if (props.block.kind === 'quote') return <Quote {...props} />;
  if (props.block.kind === 'call_to_action') return <CallToAction {...props} />;
  const isThreaded =
    props.block.kind === 'steps' &&
    entriesOf(props.block, props.language).length === threadStepCount;
  if (isThreaded) return <ThreadedSteps {...props} />;
  return <Entries {...props} />;
}
