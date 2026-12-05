/**
 * BuilderBlocks: the page builder's five blocks as visitors see them (story S1-E11-34; bundle
 * CMS-2b): picture and text, cards, steps, a quote and a call to action. Since NEWLOOK-3d (board
 * A10 of the website new look) the steps sit in one lilac box, centred, each under a big numbered
 * circle; cards are Isabelline boxes; a quote is the sky block in the reading font; the call to
 * action is a box. The Steps block carries the id the hero's "How it works" jumps to.
 *
 * Every block is real HTML with an h2, like the other blocks (one heading order). Long text is the
 * CMS's safe Markdown subset (CmsMarkdown); card and step words are plain text. A call to action
 * links only to one of our pages or an https address, which the database checks before publishing.
 * Who shows it: LandingBlockView. What it calls: CmsMarkdown, LandingPicture and buttonClassName.
 */
import type { ReactNode } from 'react';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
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
              <h3 className="m-0 type-heading text-ink-heading [overflow-wrap:anywhere]">
                {entry.title}
              </h3>
              <p className="m-0 type-body text-ink-muted [overflow-wrap:anywhere]">{entry.body}</p>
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
 * A quote and, when given, who said it.
 *
 * @returns the figure
 */
function Quote({ block, language }: BuilderBlockProps) {
  const source = wordsOf(block, language, 'source');
  return (
    <figure className="m-0 flex flex-col gap-3 rounded-card bg-card-sky p-6 text-on-card lg:p-10">
      <blockquote className="m-0 font-story type-title text-on-card">
        <p className="m-0 [overflow-wrap:anywhere]">{wordsOf(block, language, 'quote')}</p>
      </blockquote>
      {source !== '' && <figcaption className="type-meta text-on-card">{source}</figcaption>}
    </figure>
  );
}

/**
 * A call to action: a heading, a line of words and one button-styled link.
 *
 * @returns the section
 */
function CallToAction(props: BuilderBlockProps) {
  const { block, language } = props;
  const body = wordsOf(block, language, 'body');
  return (
    <section className="box-surface flex flex-col items-start gap-3 rounded-card border p-6 lg:p-10">
      <BlockHeading {...props} />
      {body !== '' && <p className="m-0 text-ink-muted">{body}</p>}
      <a href={safeLandingLink(block.link)} className={buttonClassName({ variant: 'primary' })}>
        {wordsOf(block, language, 'button_label')}
      </a>
    </section>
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
  return <Entries {...props} />;
}
