/**
 * The three card drawings of NEWLOOK-13b part 1: a story (board P02, lilac), a classic (P03,
 * deep plum) and a writer (P03, sky), plus each card's alt text (P07: every card has one).
 * Sizes, colours and fonts are the board kit's (design/boards/newlook/kit/ag.css, .lpc and .lp-*).
 *
 * Who calls it: worker.ts. What it calls: the shared pieces in cards.ts.
 */
import {
  box,
  CARD_HEIGHT,
  CARD_WIDTH,
  cardColours,
  cardTitleSize,
  chaptersPhrase,
  coverColourFor,
  coverTitleSize,
  fillIn,
  isLightColour,
  storiesPhrase,
  words,
  type CardBrand,
  type CardDetails,
  type CardNode,
  type CardWords,
  type StoryCardDetails,
  type WriterCardDetails,
} from './cards.ts';

/** The cover's width on a story or classic card (the board's .lp-left .cv, 300 px). */
const COVER_WIDTH = 300;

/** The fonts the drawing loads under these names (index.ts). */
const READING_FONT = 'Literata';
const INTERFACE_FONT = 'Inter';
const WORDMARK_FONT = 'Funnel Display';

/**
 * The card's frame: its colour, padding and the two columns (board .lpc).
 *
 * @param background - the card's colour
 * @param textColour - its words' colour
 * @param children - the left column and the words
 * @returns the card
 */
function cardFrame(background: string, textColour: string, children: CardNode[]): CardNode {
  return box(
    {
      width: CARD_WIDTH,
      height: CARD_HEIGHT,
      padding: '72px 80px',
      gap: 64,
      background,
      color: textColour,
      fontFamily: INTERFACE_FONT,
      alignItems: 'center',
    },
    children,
  );
}

/**
 * A story's cover: its colour (or the plain cover) with the title on the paper label, and the
 * author's name at the foot for a classic (board .cv, .cv b, .cv .by).
 *
 * @param details - the story's details
 * @returns the cover
 */
function coverOf(details: StoryCardDetails): CardNode {
  const colour = coverColourFor(details);
  const isPlain = colour === null;
  const labelFontSize = coverTitleSize(details.title, COVER_WIDTH);
  const label = words(
    {
      position: 'absolute',
      left: COVER_WIDTH * 0.096,
      right: COVER_WIDTH * 0.096,
      top: COVER_WIDTH * 1.5 * 0.12,
      padding: `${COVER_WIDTH * 0.05}px ${COVER_WIDTH * 0.04}px`,
      borderRadius: 4,
      background: isPlain ? cardColours.box : cardColours.label,
      color: cardColours.ink,
      fontFamily: READING_FONT,
      fontWeight: 600,
      fontSize: labelFontSize,
      lineHeight: 1.25,
      textAlign: 'center',
    },
    details.title,
  );
  const parts: CardNode[] = [label];
  if (details.kind === 'classic') parts.push(coverByline(details.writer, colour));
  return box(
    {
      position: 'relative',
      width: COVER_WIDTH,
      height: COVER_WIDTH * 1.5,
      flexShrink: 0,
      borderRadius: 8,
      background: colour ?? cardColours.white,
      border: isPlain ? `1px solid ${cardColours.line}` : 'none',
      boxShadow: '0 18px 40px rgba(42,14,51,0.24)',
    },
    parts,
  );
}

/**
 * The author's name at the foot of a classic's cover, dark on a light colour.
 *
 * @param author - the author's name
 * @param colour - the cover's colour, or null for the plain cover
 * @returns the line
 */
function coverByline(author: string, colour: string | null): CardNode {
  const isDark = colour !== null && !isLightColour(colour);
  return words(
    {
      position: 'absolute',
      left: 0,
      right: 0,
      bottom: COVER_WIDTH * 1.5 * 0.05,
      textAlign: 'center',
      fontWeight: 600,
      fontSize: Math.round(COVER_WIDTH * 0.052),
      lineHeight: 1.3,
      color: isDark ? cardColours.white : cardColours.ink,
    },
    author,
  );
}

/**
 * The logo and product name at the card's bottom right (board .lp-brand).
 *
 * @param brand - the brand
 * @param onDark - true on the deep plum card, which takes the light logo
 * @returns the mark
 */
function brandMark(brand: CardBrand, onDark: boolean): CardNode {
  return box(
    {
      alignItems: 'center',
      gap: 12,
      marginLeft: 'auto',
      fontFamily: WORDMARK_FONT,
      fontWeight: 700,
      fontSize: 32,
      lineHeight: '36px',
    },
    [
      { type: 'img', props: { src: onDark ? brand.logoOnDark : brand.logo, width: 36, height: 40 } },
      brand.name,
    ],
  );
}

/**
 * The card's foot: one line of facts and the brand (board .lp-foot, .lp-fl).
 *
 * @param factsLine - the facts, or an empty text
 * @param brand - the brand
 * @param onDark - true on a dark card
 * @returns the foot
 */
function cardFoot(factsLine: string, brand: CardBrand, onDark: boolean): CardNode {
  return box({ alignItems: 'center', justifyContent: 'space-between', gap: 24, minHeight: 48 }, [
    words({ fontWeight: 600, fontSize: 22, lineHeight: '28px' }, factsLine),
    brandMark(brand, onDark),
  ]);
}

/**
 * The words column: the top block centred in the room left, the foot at the bottom (board
 * .lp-txt, .lp-top).
 *
 * @param top - the top block's parts
 * @param foot - the foot
 * @returns the column
 */
function wordsColumn(top: CardNode[], foot: CardNode): CardNode {
  return box({ flexDirection: 'column', justifyContent: 'space-between', flexGrow: 1, minWidth: 0, height: 486 }, [
    box({ flexDirection: 'column', gap: 20, marginTop: 'auto', marginBottom: 'auto' }, top),
    foot,
  ]);
}

/**
 * The chips above a story's title: category, genre and status (board .lp-facts).
 *
 * @param labels - the chips' words
 * @returns the row of chips
 */
function factChips(labels: string[]): CardNode {
  return box(
    { gap: 12, flexWrap: 'wrap' },
    labels.map((label) =>
      box(
        {
          height: 48,
          padding: '0 18px',
          alignItems: 'center',
          borderRadius: 12,
          background: cardColours.white,
          border: `1px solid ${cardColours.line}`,
          color: cardColours.ink,
          fontWeight: 600,
          fontSize: 20,
        },
        label,
      ),
    ),
  );
}

/**
 * The big title beside the cover (board .lp-t), sized so the whole title fits.
 *
 * @param title - the title
 * @param colour - its colour
 * @returns the title
 */
function cardTitle(title: string, colour: string): CardNode {
  const { fontSize, lineHeight } = cardTitleSize(title);
  return words(
    { fontFamily: READING_FONT, fontWeight: 600, fontSize, lineHeight: `${lineHeight}px`, letterSpacing: -0.02 * fontSize, color: colour },
    title,
  );
}

/**
 * Two lines of a blurb or a writer's line, cut with an ellipsis after the second (board .lp-l).
 *
 * @param text - the words
 * @param colour - their colour
 * @returns the paragraph
 */
function twoLines(text: string, colour: string): CardNode {
  return words({ fontSize: 26, lineHeight: '38px', color: colour, lineClamp: 2 }, text);
}

/**
 * A story's card (board P02): chips, title, writer, two lines of blurb, then chapters and status,
 * or "For mature readers" for an Adult story.
 *
 * @param details - the story's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function storyCard(details: StoryCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const chips = [
    details.category_slug === null ? null : (cardWords.card.categories[details.category_slug] ?? null),
    details.genre,
    cardWords.card[details.completion],
  ].filter((chip): chip is string => chip !== null && chip !== '');
  const top: CardNode[] = [factChips(chips), cardTitle(details.title, cardColours.ink)];
  top.push(words({ fontWeight: 600, fontSize: 26, lineHeight: '32px' }, details.writer));
  if (details.blurb !== null) top.push(twoLines(details.blurb, cardColours.body));
  const isAdult = details.rating === '18_plus';
  const footFacts = [chaptersPhrase(details, cardWords)];
  if (isAdult) footFacts.push(cardWords.card.forMatureReaders);
  // P02: an Adult story's card sits on the Isabelline box colour, the others on lilac.
  const background = isAdult ? cardColours.box : cardColours.lilac;
  return cardFrame(background, cardColours.ink, [
    coverOf(details),
    wordsColumn(top, cardFoot(footFacts.join(' · '), brand, false)),
  ]);
}

/**
 * A classic's card (board P03): deep plum, "Classic", title, author and year, then chapters and
 * "Public domain" (the source and licence stay on the page).
 *
 * @param details - the classic's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function classicCard(details: StoryCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const byline = details.year === null ? details.writer : `${details.writer} · ${details.year}`;
  const top: CardNode[] = [
    words({ fontWeight: 600, fontSize: 20, lineHeight: '24px', letterSpacing: 3.2, textTransform: 'uppercase' }, cardWords.card.classic),
    cardTitle(details.title, cardColours.white),
    words({ fontWeight: 600, fontSize: 26, lineHeight: '34px' }, byline),
  ];
  const footFacts = `${chaptersPhrase(details, cardWords)} · ${cardWords.card.publicDomain}`;
  return cardFrame(cardColours.ink, cardColours.white, [
    coverOf(details),
    wordsColumn(top, cardFoot(footFacts, brand, true)),
  ]);
}

/**
 * A writer's card (board P03): the initial in a white circle, the name, their line, then their
 * stories and chapters. Never likes, reads or followers (P07).
 *
 * @param details - the writer's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function writerCard(details: WriterCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const initial = Array.from(details.name)[0]?.toLocaleUpperCase(details.language) ?? '';
  const face = box(
    {
      width: 240,
      height: 240,
      flexShrink: 0,
      borderRadius: 120,
      background: cardColours.white,
      border: `5px solid ${cardColours.ink}`,
      alignItems: 'center',
      justifyContent: 'center',
      fontFamily: READING_FONT,
      fontWeight: 600,
      fontSize: 116,
      color: cardColours.ink,
    },
    initial,
  );
  const top: CardNode[] = [cardTitle(details.name, cardColours.ink)];
  if (details.line !== null) top.push(twoLines(details.line, cardColours.body));
  top.push(factChips([storiesPhrase(details, cardWords), chaptersPhrase(details, cardWords)]));
  return cardFrame(cardColours.sky, cardColours.ink, [face, wordsColumn(top, cardFoot('', brand, false))]);
}

/**
 * The drawing for one card's details.
 *
 * @param details - what the card shows
 * @param cardWords - the words of the card's language
 * @param brand - the brand
 * @returns the card's tree
 */
export function cardTreeFor(details: CardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  if (details.kind === 'writer') return writerCard(details, cardWords, brand);
  if (details.kind === 'classic') return classicCard(details, cardWords, brand);
  return storyCard(details, cardWords, brand);
}

/**
 * The card's alt text (board P02/P03 "Alt text" lines), without the user ID or any number that
 * moves fast.
 *
 * @param details - what the card shows
 * @param cardWords - the words of the card's language
 * @param siteName - the product name
 * @returns the alt text
 */
export function cardAltText(details: CardDetails, cardWords: CardWords, siteName: string): string {
  if (details.kind === 'writer') {
    const stories = storiesPhrase(details, cardWords);
    return fillIn(cardWords.alt.writer, { name: details.name, site: siteName, stories });
  }
  if (details.kind === 'classic') {
    return fillIn(cardWords.alt.classic, { title: details.title, author: details.writer, site: siteName });
  }
  const template = details.rating === '18_plus' ? cardWords.alt.matureStory : cardWords.alt.story;
  return fillIn(template, { title: details.title, writer: details.writer, site: siteName });
}
