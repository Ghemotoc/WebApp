/**
 * ChapterText: a chapter's stored Markdown shown as reading text (story S1-E3-03 for the
 * writer's preview; the reader uses it from S1-E4-01a; pictures from S1-E3-09; music and video
 * cards from S1-E3-10).
 *
 * Safety (CLAUDE.md rule 8, sanitised before display), through SafeMarkdown (src/components/ui/):
 * raw HTML is never rendered; only the chapter's allowed elements are drawn (paragraphs, headings 2 and 3, bold,
 * italic, quote, lists, the scene break, links, line breaks and chapter pictures), anything else
 * is unwrapped to its words; links keep only http, https and mailto addresses and get
 * rel="nofollow ugc noopener" and open in a new tab.
 * Pictures (S1-E3-09): only a "picture:<ID>" address is kept for an image, and it is drawn by
 * ChapterPicture from the state the database sent, never from an address in the text. An image
 * from anywhere else (an http address) is dropped.
 * Music and video cards (S1-E3-10): an "embed:<ID>" image address is drawn by ChapterEmbed from
 * the card the database sent; nothing loads from the service until the reader presses play, and
 * the card's own code loads only for a chapter that has one.
 * Blocks (S1-E4-11): every top-level part is marked with the blocks it holds (lib/numberBlocks.ts),
 * so a passage or picture can be shared as a link to its spot, and a shared passage is highlighted.
 * A picture readers may share gets the Share button the reader passes in (pictureShare).
 * Paragraph comments (S1-E6-06): when the reader passes paragraphAddon, each top-level paragraph
 * sits in a row (.tmc-paragraph-row) with the addon (the comment marker) placed over its edge
 * (in the right margin from 1024 px since Robert, 24 Nov 2026, at the top right corner below that).
 * Poems (MUST-2): with isPoem, lib/poemStanzas.ts draws stanzas and lines, styled by `.tmc-poem`;
 * with isCentredPoem too (LAYOUTS-4), every line is centred and indents are left out.
 * Film scripts (S1-E3-25): with isScript, lib/filmScript.ts classes the lines (`.tmc-script`).
 * Plays (LAYOUTS-3, board B16): with isPlay, lib/playScript.ts gives each speech its name column
 * and each stage direction its italics, styled by `.tmc-play` (the same styles as the editor's).
 * First screenful (the reader speed check, 25 Nov 2026; S1-E4-01's "readable within 2 seconds"):
 * with firstDrawBlocks, the first draw holds only that many blocks and the rest follows one frame
 * after the first paint (lib/firstScreenful.ts). Reading the whole of a 2,000-word chapter's
 * Markdown took about 280 ms on a phone with the CPU four times slower, all of it in front of
 * the first paragraph. The blocks keep their numbers, so links to a spot and comments still match.
 * Footnotes (BOOKS-D05b, board B15): a "footnote:" link is drawn as its raised number
 * (FootnoteMarker, numbered by lib/numberFootnotes.ts) and the notes are listed under the text
 * (ChapterFootnoteList) once the whole text is drawn; both are fetched only for a chapter with a note.
 * Look: the shared `.tmc-chapter-text` styles (src/styles/index.css), board 4.3 and 3.5.
 * Who uses it: ChapterPreviewDialog (src/features/writing/); the chapter reader.
 */
import type { Element, ElementContent } from 'hast';
import type { Components, ExtraProps, Options } from 'react-markdown';
import {
  createContext,
  lazy,
  Suspense,
  useContext,
  useEffect,
  useId,
  useMemo,
  useState,
  type ComponentPropsWithoutRef,
  type ComponentType,
} from 'react';
import { useTranslation } from 'react-i18next';

import { SafeMarkdown } from '@/components/ui/SafeMarkdown';
import { safeMarkdownElements } from '@/components/ui/safeMarkdownElements';
import type { EmbedView } from '@/features/embeds/api/embeds';
import type { PictureView } from '@/features/pictures/api/pictures';
import { ChapterPicture } from '@/features/pictures/components/ChapterPicture';
import { chapterBlocks, type SpotRange } from '@/lib/chapter-blocks';
import { embedIdFromAddress } from '@/lib/chapter-embeds';
import { FOOTNOTE_ADDRESS, isFootnoteAddress } from '@/lib/chapter-footnotes';
import { pictureIdFromAddress } from '@/lib/chapter-pictures';
import { isAllowedLink } from '@/lib/safe-links';

import { firstScreenful } from '../lib/firstScreenful';
import { numberBlocks } from '../lib/numberBlocks';
import { numberFootnotes } from '../lib/numberFootnotes';
import { filmScript } from '../lib/filmScript';
import { playScript } from '../lib/playScript';
import { poemStanzas } from '../lib/poemStanzas';
import { languageAttributes } from '@/lib/text-direction';

/**
 * The footnote pieces (BOOKS-D05b), fetched only for a chapter that has a note, so a plain
 * chapter's first load stays inside the reader's script budget (1,320 KB, S1-E4-01b;
 * e2e/reader-performance.spec.ts).
 */
const FootnoteMarker = lazy(async () => {
  const module = await import('./FootnoteMarker');
  return { default: module.FootnoteMarker };
});
const ChapterFootnoteList = lazy(async () => {
  const module = await import('./ChapterFootnoteList');
  return { default: module.ChapterFootnoteList };
});
// A music or video card loads only in a chapter that has one: most chapters have none, and the
// reader's script stays under its 1,320 KB budget (reader-performance.spec.ts; COOK-2b).
const ChapterEmbed = lazy(async () => {
  const module = await import('@/features/embeds/components/ChapterEmbed');
  return { default: module.ChapterEmbed };
});

/**
 * Whether an image address is one of ours: a chapter picture or a music or video card.
 *
 * @param address - the image's address from the Markdown
 * @returns true for "picture:<ID>" and "embed:<ID>"
 */
function isMediaAddress(address: string): boolean {
  return pictureIdFromAddress(address) !== null || embedIdFromAddress(address) !== null;
}

/**
 * Whether to keep an address: only a safe link, a chapter picture, a music or video card or a
 * footnote (BOOKS-D05b).
 *
 * @param url - the address from the Markdown
 * @returns true to keep it; SafeMarkdown drops the rest
 */
function isKeptAddress(url: string): boolean {
  return isAllowedLink(url) || isMediaAddress(url) || isFootnoteAddress(url);
}

/**
 * Whether a paragraph holds a picture or a card, so it is drawn as a block instead of a <p>
 * (a figure or a card can't sit inside a paragraph).
 *
 * @param node - the paragraph's element
 * @returns true when one of its children is an image with a picture or card address
 */
function holdsMedia(node: Element | undefined): boolean {
  return (node?.children ?? []).some(
    (child: ElementContent) =>
      child.type === 'element' &&
      child.tagName === 'img' &&
      isMediaAddress(String(child.properties.src ?? '')),
  );
}

/** What the text needs. */
export interface ChapterTextProps {
  /** The chapter body as stored. */
  markdown: string;
  /** The story's language, which can differ from the interface (WCAG 3.1.2). */
  language: string;
  /**
   * True for a poem (MUST-2): each paragraph is drawn as a stanza and each line as a line, with
   * a hanging indent for long lines (lib/poemStanzas.ts).
   */
  isPoem?: boolean;
  /** True for a poem whose lines are centred, indents left out (LAYOUTS-4, board B17). */
  isCentredPoem?: boolean;
  /** True when a poem shows every fifth line's number in the margin (board D15's switch). */
  hasLineNumbers?: boolean;
  /**
   * True for a play (LAYOUTS-3): each speech is drawn with its name in a column, each stage
   * direction in italics (lib/playScript.ts).
   */
  isPlay?: boolean;
  /** True for a film script (S1-E3-25): lib/filmScript.ts classes the lines. */
  isScript?: boolean;
  className?: string;
  /** Each picture's state and address, by ID, from get_chapter() or my_picture_states(). */
  pictures?: Record<string, PictureView>;
  /** Each music or video card, by ID, from get_chapter() or my_embeds() (S1-E3-10). */
  embeds?: Record<string, EmbedView>;
  /** The writer's name, for a card's "Added by". */
  writerName?: string | null;
  /**
   * True on the reader, where each visible picture and card has a Report button (S1-E3-09 and
   * S1-E3-10 criterion 4).
   */
  canReportMedia?: boolean;
  /** The shared passage to highlight, from the address (S1-E4-11), or null. */
  spot?: SpotRange | null;
  /** The reader's Share button for a visible picture (S1-E4-11); left out, there is none. */
  pictureShare?: ComponentType<PictureShareProps>;
  /**
   * What sits beside each top-level paragraph (S1-E6-06: the reader's comment marker), given the
   * paragraph's block number; left out, paragraphs are drawn on their own.
   */
  paragraphAddon?: ComponentType<{ block: number }>;
  /**
   * How many blocks the first draw holds; the rest follows one frame after the first paint (the
   * reader speed check, 25 Nov 2026). Left out, the whole text is drawn at once.
   */
  firstDrawBlocks?: number;
}

/** What a picture's Share button is given. */
export interface PictureShareProps {
  pictureId: string;
  alt: string;
  /** The picture's signed address, for drawing the picture card. */
  url: string;
}

/** What the picture and card drawers read. */
interface ChapterMedia {
  pictures: Record<string, PictureView>;
  embeds: Record<string, EmbedView>;
  writerName: string | null;
  canReport: boolean;
  pictureShare: ComponentType<PictureShareProps> | null;
  paragraphAddon: ComponentType<{ block: number }> | null;
  /** The start of this text's footnote ids (BOOKS-D05b). */
  idPrefix: string;
}

/** What the drawers below read; set by ChapterText around the text. */
const ChapterMediaContext = createContext<ChapterMedia>({
  pictures: {},
  embeds: {},
  writerName: null,
  canReport: false,
  pictureShare: null,
  paragraphAddon: null,
  idPrefix: 'chapter',
});

/**
 * Draws one of our images: a chapter picture or a music or video card. It reads the media from
 * ChapterMediaContext rather than from a prop, so the drawers below stay the same functions on
 * every render: if they were new each time, React would rebuild every card on any re-render and a
 * playing video would stop by itself (found by the S1-E3-10 browser test).
 *
 * @param address - the image's address
 * @param alt - its alt text (a card's title in the text)
 * @returns the picture or card, or nothing for any other address
 */
function MediaImage({ address, alt }: { address: string; alt: string }) {
  const media = useContext(ChapterMediaContext);
  const pictureId = pictureIdFromAddress(address);
  if (pictureId !== null) {
    const view = media.pictures[pictureId];
    const PictureShare = media.pictureShare;
    return (
      <>
        <ChapterPicture pictureId={pictureId} alt={alt} view={view} canReport={media.canReport} />
        {/* Only a picture readers can see may be shared (S1-E4-11 legal note). */}
        {PictureShare !== null && view?.state === 'visible' && view.url !== null && (
          <Suspense fallback={null}>
            <PictureShare pictureId={pictureId} alt={alt} url={view.url} />
          </Suspense>
        )}
      </>
    );
  }
  const embedId = embedIdFromAddress(address);
  if (embedId === null) return null;
  return (
    <Suspense fallback={null}>
      <ChapterEmbed
        embedId={embedId}
        fallbackTitle={alt}
        view={media.embeds[embedId]}
        writerName={media.writerName}
        canReport={media.canReport}
      />
    </Suspense>
  );
}

/**
 * Draws one paragraph. A paragraph holding a picture or a card is a block (a figure can't sit in
 * a <p>). With a paragraph addon (S1-E6-06), a top-level paragraph shares a row with it; the
 * block marks (data-block, the highlight) stay on the paragraph itself, where the share bar and
 * the shared-passage highlight look for them.
 *
 * @param props - the paragraph's attributes and its hast node
 * @returns the paragraph
 */
function ChapterParagraph({ node, ...props }: ComponentPropsWithoutRef<'p'> & ExtraProps) {
  const media = useContext(ChapterMediaContext);
  if (holdsMedia(node)) return <div {...props} />;
  const Addon = media.paragraphAddon;
  // Only top-level paragraphs are numbered (lib/numberBlocks.ts); those inside a quote or a list aren't.
  const block = Number((props as Record<string, unknown>)['data-block']);
  if (Addon === null || !Number.isInteger(block) || block < 1) return <p {...props} />;
  return (
    <div className="tmc-paragraph-row">
      <p {...props} />
      <Addon block={block} />
    </div>
  );
}

/**
 * Whether the chapter has at least one footnote, so the notes' code is fetched only then.
 *
 * @param markdown - the chapter as stored
 * @returns true when a "(footnote:)" address is in the text
 */
function hasFootnote(markdown: string): boolean {
  return markdown.includes(`](${FOOTNOTE_ADDRESS})`);
}

/**
 * Draws one link: a footnote as its raised number (BOOKS-D05b), a safe address as a link that is
 * never followed for ranking and never given the page's opener (CLAUDE.md rule 8), anything else
 * as its words only.
 *
 * @param props - the link's address, its words and its hast node
 * @returns the drawn link
 */
function ChapterLink({ href, children, ...props }: ComponentPropsWithoutRef<'a'> & ExtraProps) {
  const media = useContext(ChapterMediaContext);
  const footnoteNumber = Number((props as Record<string, unknown>)['data-footnote']);
  if (href !== undefined && isFootnoteAddress(href) && Number.isInteger(footnoteNumber)) {
    // While the marker's code arrives, the number shows raised as plain text in its place.
    return (
      <Suspense fallback={<sup>{footnoteNumber}</sup>}>
        <FootnoteMarker number={footnoteNumber} idPrefix={media.idPrefix}>
          {children}
        </FootnoteMarker>
      </Suspense>
    );
  }
  if (href === undefined || !isAllowedLink(href)) return <>{children}</>;
  return (
    <a href={href} rel="nofollow ugc noopener" target="_blank">
      {children}
    </a>
  );
}

/** The element drawers: links, the stray heading 1, paragraphs, pictures and cards. Defined once. */
const chapterComponents: Components = {
  a: ChapterLink,
  // A heading 1 can't be stored (the editor snaps it), but if one ever arrives it reads as h2.
  h1: ({ children }) => <h2>{children}</h2>,
  // The block marks (data-block, the highlight) are passed on, so a picture's block keeps them.
  p: ChapterParagraph,
  img: ({ src, alt }) => (
    <MediaImage address={typeof src === 'string' ? src : ''} alt={alt ?? ''} />
  ),
};

/** How the text is laid out: a poem (left or centred, LAYOUTS-4), a play, a script or prose. */
type TextLayout = 'poem' | 'centredPoem' | 'play' | 'script' | 'prose';

/** The class each layout adds to the text (the `.tmc-poem` and `.tmc-play` styles). */
const layoutClassName: Record<TextLayout, string> = {
  poem: 'tmc-poem',
  centredPoem: 'tmc-poem tmc-poem--centre',
  play: 'tmc-play',
  script: 'tmc-script',
  prose: '',
};

/**
 * The rehype plugins: the block numbers and the highlight, and a poem's stanzas and lines or a
 * play's speeches and directions. Worked out again only when the text, the spot, the layout or the
 * interface language changes.
 *
 * @param markdown - the chapter body
 * @param spot - the shared passage, or null
 * @param layout - the text's layout
 * @param hasLineNumbers - true when a poem numbers every fifth line (board D15)
 * @returns the plugin list for SafeMarkdown
 */
function useChapterPlugins(
  markdown: string,
  spot: SpotRange | null,
  layout: TextLayout,
  hasLineNumbers: boolean,
) {
  const { t } = useTranslation('reading');
  return useMemo<Options['rehypePlugins']>(() => {
    const numbered: NonNullable<Options['rehypePlugins']> = [
      [numberBlocks, { blocks: chapterBlocks(markdown), highlight: spot }],
      numberFootnotes,
    ];
    if (layout === 'play') return [...numbered, playScript];
    if (layout === 'script') return [...numbered, filmScript];
    if (layout === 'prose') return numbered;
    const stanzaLabel = (number: number) => t('poem.stanza', { number });
    const isCentred = layout === 'centredPoem';
    return [...numbered, [poemStanzas, { stanzaLabel, isCentred, hasLineNumbers }]];
  }, [markdown, spot, layout, hasLineNumbers, t]);
}

/**
 * The elements a chapter may hold. A poem's lines and a play's names and lines are spans the
 * plugins make (raw HTML is never drawn, so none come from the text).
 *
 * @param layout - the text's layout
 * @returns the element names SafeMarkdown keeps
 */
function chapterElements(layout: TextLayout): string[] {
  // A script's lines are paragraphs, headings and quotes, as in prose.
  return layout === 'prose' || layout === 'script'
    ? [...safeMarkdownElements.chapter, 'h1']
    : [...safeMarkdownElements.chapter, 'h1', 'span'];
}

/**
 * The layout from the switches; a poem wins if both are ever set.
 *
 * @param switches - isPoem, isPlay, isScript (S1-E3-25) and isCentred, a centred poem (LAYOUTS-4)
 * @returns the layout
 */
function textLayoutOf(switches: {
  isPoem: boolean;
  isPlay: boolean;
  isScript: boolean;
  isCentred: boolean;
}): TextLayout {
  if (switches.isPoem) return switches.isCentred ? 'centredPoem' : 'poem';
  if (switches.isScript) return 'script';
  return switches.isPlay ? 'play' : 'prose';
}

/**
 * The Markdown to draw now: the first blocks on the first draw when firstDrawBlocks is given,
 * then, from the frame after the first paint, the whole text.
 *
 * @param markdown - the chapter body
 * @param firstDrawBlocks - how many blocks the first draw holds, or undefined for all of them
 * @returns the Markdown to draw, and whether it leaves part of the chapter out for now
 */
function useDrawnMarkdown(
  markdown: string,
  firstDrawBlocks: number | undefined,
): { drawnMarkdown: string; isPartial: boolean } {
  const [isWhole, setIsWhole] = useState(firstDrawBlocks === undefined);
  useEffect(() => {
    if (isWhole) return undefined;
    // Step 1: the first frame callback runs just before the browser paints the first blocks.
    let secondFrame = 0;
    const firstFrame = requestAnimationFrame(() => {
      // Step 2: the second runs after that paint, so the rest is drawn in the next pass.
      secondFrame = requestAnimationFrame(() => setIsWhole(true));
    });
    // Step 3: leaving the text before then cancels both.
    return () => {
      cancelAnimationFrame(firstFrame);
      cancelAnimationFrame(secondFrame);
    };
  }, [isWhole]);
  return useMemo(() => {
    // Step 4: once the first paint is done (or no first draw was asked for), the whole text.
    if (isWhole || firstDrawBlocks === undefined)
      return { drawnMarkdown: markdown, isPartial: false };
    // Step 5: before it, the first blocks only; a short chapter is whole already.
    const firstBlocks = firstScreenful(markdown, firstDrawBlocks);
    return { drawnMarkdown: firstBlocks, isPartial: firstBlocks.length < markdown.length };
  }, [isWhole, markdown, firstDrawBlocks]);
}

/**
 * What the drawers read for one text: its pictures, cards, the writer's name, the Share button,
 * the paragraph addon and the start of its footnote ids. Kept the same object while nothing in it
 * changes, so the drawers don't rebuild a playing card.
 *
 * @param props - the text's props
 * @returns the media for ChapterMediaContext
 */
function useChapterMedia(props: ChapterTextProps): ChapterMedia {
  const { pictures = {}, embeds = {}, writerName = null, canReportMedia = false } = props;
  const { pictureShare, paragraphAddon } = props;
  // The start of this text's footnote ids, safe in an address (#…-footnote-ref-2; BOOKS-D05b).
  const idPrefix = `chapter-${useId().replace(/[^a-zA-Z0-9_-]/g, '')}`;
  return useMemo(
    () => ({
      pictures,
      embeds,
      writerName,
      canReport: canReportMedia,
      pictureShare: pictureShare ?? null,
      paragraphAddon: paragraphAddon ?? null,
      idPrefix,
    }),
    [pictures, embeds, writerName, canReportMedia, pictureShare, paragraphAddon, idPrefix],
  );
}

/**
 * Renders the text.
 *
 * @returns the chapter's words as HTML, with its pictures and cards where they sit
 */
export function ChapterText(props: ChapterTextProps) {
  const { markdown, language, isPoem = false, isPlay = false, className = '', spot = null } = props;
  const isScript = props.isScript === true;
  const isCentred = props.isCentredPoem === true;
  const layout = textLayoutOf({ isPoem, isPlay, isScript, isCentred });
  const media = useChapterMedia(props);
  // The first screenful first, when the caller asks for it; then the whole text.
  const { drawnMarkdown, isPartial } = useDrawnMarkdown(markdown, props.firstDrawBlocks);
  const hasLineNumbers = props.hasLineNumbers === true;
  const rehypePlugins = useChapterPlugins(drawnMarkdown, spot, layout, hasLineNumbers);
  // The words themselves, read from the Markdown again only when the text, the spot or the layout
  // changes. react-markdown reads the whole text on every draw, and the reader draws again for
  // each small change around the text (the progress, the settings, the comment counts): each of
  // those read a 2,000-word chapter again, about 100 ms on a phone with the CPU four times slower
  // (the reader speed check, 25 Nov 2026).
  const words = useMemo(
    () => (
      <SafeMarkdown
        text={drawnMarkdown}
        elements={chapterElements(layout)}
        keepAddress={isKeptAddress}
        rehypePlugins={rehypePlugins}
        components={chapterComponents}
      />
    ),
    [drawnMarkdown, layout, rehypePlugins],
  );
  // data-story-text marks the reader's own text size (Aa), which the look check leaves out
  // (e2e/support/lookCheck.ts; design books look rules, Section 1).
  return (
    <>
      <div
        {...languageAttributes(language)}
        data-story-text=""
        className={`tmc-chapter-text ${layoutClassName[layout]} ${className}`}
      >
        <ChapterMediaContext.Provider value={media}>{words}</ChapterMediaContext.Provider>
        {/* While only the first blocks are drawn, an empty block holds the rest's place for that one
          frame, so the end of the chapter stays far below the screen: without it the end row
          would come within reach for a moment and fetch the Share button and the comments, which
          wait until the reader is near the end (ShareButtonWhenNear; the reader's script budget,
          e2e/reader-performance.spec.ts). */}
        {isPartial && <div aria-hidden="true" style={{ height: '200vh' }} />}
      </div>
      {/* The notes under the text (board B15), once the whole text is drawn. They sit after the
          text's box, so the chapter text's list and heading styles don't reach them. */}
      {!isPartial && hasFootnote(markdown) && (
        <Suspense fallback={null}>
          <ChapterFootnoteList markdown={markdown} language={language} idPrefix={media.idPrefix} />
        </Suspense>
      )}
    </>
  );
}
