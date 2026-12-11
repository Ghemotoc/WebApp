/**
 * The card drawings of NEWLOOK-13b part 3 (board P05): the site's own card (also the fallback for
 * any page without one), a help page (lilac), a writing guide (pink), a landing page (its theme's
 * colour), the sign-up page (raspberry, a call to join) and an invite link (deep plum), with each
 * card's alt text (P07: every card has one).
 *
 * The rules these drawings keep:
 * - P05: the sign-up and invite cards carry no offer line. Board P05 draws "Pro is free for 12
 *   (24) months. No card needed."; public copy never says "No card needed" and never names a
 *   minimum age (Robert, 10 Dec 2026), and offers change, so the picture would go stale.
 * - P07: a card's words are the page's own (website-words.ts); nothing a member wrote.
 * Who calls it: drawings.ts (cardTreeFor, cardAltText). What it calls: the pieces in
 * card-parts.ts, the words in website-words.ts and the shared helpers in cards.ts.
 */
import {
  cardFoot,
  cardFrame,
  cardTitle,
  coverOf,
  FACE_SIZE,
  iconCircle,
  kicker,
  READING_FONT,
  storyCover,
  twoLines,
  WORDMARK_FONT,
  wordsColumn,
} from './card-parts.ts';
import {
  box,
  canDrawCard,
  cardColours,
  fillIn,
  isLightColour,
  words,
  type CardBrand,
  type CardNode,
  type CardWords,
  type GuideCardDetails,
  type HelpCardDetails,
  type JoinCardDetails,
  type LandingCardDetails,
  type SiteCardDetails,
  type WebsiteCardDetails,
} from './cards.ts';
import { linkPreviewPalette } from '../../../server/link-preview-palette.ts';
import { guideMinutes, guideWords, helpWords, homeHeadline, homeLede, landingWords } from './website-words.ts';

/** The raspberry of the sign-up card and the invite card's button (board .lpc.rasp, .lp-cta). */
const RASPBERRY = '#BA1650';

/** The site card's covers: 160 px wide, 20 px apart, the second 56 px lower (board .lp-two). */
const SITE_COVER_WIDTH = 160;
const SITE_COVER_GAP = 20;
const SITE_COVERS_WIDTH = SITE_COVER_WIDTH * 2 + SITE_COVER_GAP;

/** The line icons of board P05, on a 24 px grid. */
const icons = {
  help: '<circle cx="12" cy="12" r="9"/><path d="M9.5 9a2.5 2.5 0 1 1 3.5 2.3c-.7.3-1 1-1 1.7v.5"/><path d="M12 17h.01"/>',
  guide: '<path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/>',
  contest:
    '<path d="M7 4h10v5a5 5 0 0 1-10 0z"/><path d="M7 6H4a3 3 0 0 0 3 4"/><path d="M17 6h3a3 3 0 0 1-3 4"/>' +
    '<path d="M12 14v4"/><path d="M8 21h8"/>',
  campaign: '<path d="M4 21V4"/><path d="M4 4h13l-2 4 2 4H4"/>',
  information: '<circle cx="12" cy="12" r="9"/><path d="M12 11v6"/><path d="M12 7.5h.01"/>',
} as const;

/**
 * A heading a size down from a story's (board .lp-t.m, 64 px), smaller when long.
 *
 * @param title - the words
 * @param colour - their colour
 * @returns the heading
 */
function mediumTitle(title: string, colour: string): CardNode {
  if (title.length > 48) return cardTitle(title, colour);
  return words(
    { fontFamily: READING_FONT, fontWeight: 600, fontSize: 64, lineHeight: '72px', letterSpacing: -1.28, color: colour },
    title,
  );
}

/**
 * The logo and the product name, big, at the top of the site card (board .lp-word).
 *
 * @param brand - the brand
 * @returns the wordmark
 */
function wordmark(brand: CardBrand): CardNode {
  return box({ alignItems: 'center', gap: 16, fontFamily: WORDMARK_FONT, fontWeight: 700, fontSize: 48, lineHeight: '52px' }, [
    { type: 'img', props: { src: brand.logo, width: 54, height: 60 } },
    brand.name,
  ]);
}

/**
 * The site card's two covers, the second a little lower (board .lp-two). A classic whose words
 * the fonts can't draw is left out; with no cover left the words take the whole card.
 *
 * @param details - the site card's details
 * @returns the covers, or null for none
 */
function siteCovers(details: SiteCardDetails): CardNode | null {
  const drawable = (details.covers ?? []).filter((cover) => canDrawCard(cover)).slice(0, 2);
  if (drawable.length === 0) return null;
  const covers = drawable.map((cover, index) =>
    box({ marginTop: index === 1 ? 56 : 0 }, [coverOf({ ...storyCover(cover), classicAuthor: null }, SITE_COVER_WIDTH)]),
  );
  return box({ gap: SITE_COVER_GAP, alignItems: 'flex-start', flexShrink: 0 }, covers);
}

/**
 * The site's own card (board P05 "Home"): the wordmark, the home page's headline and introduction,
 * the four kinds of writing, and two classics' covers on the right.
 *
 * @param details - the home page's words and the covers
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function siteCard(details: SiteCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const top: CardNode[] = [wordmark(brand), mediumTitle(homeHeadline(details.home), cardColours.ink)];
  const lede = homeLede(details.home);
  if (lede !== '') top.push(twoLines(lede, cardColours.body));
  const foot = words({ fontWeight: 600, fontSize: 26, lineHeight: '32px' }, cardWords.card.siteKinds);
  const covers = siteCovers(details);
  if (covers === null) return cardFrame(cardColours.white, cardColours.ink, [wordsColumn(top, foot, 0)]);
  // The words come first here, so the column's room is the card less the covers and the gap.
  const column = wordsColumn(top, foot, SITE_COVERS_WIDTH);
  return cardFrame(cardColours.white, cardColours.ink, [column, covers]);
}

/**
 * A card with an icon circle on the left (board P05 help, guide and landing cards).
 *
 * @param parts - the colours, icon, kicker, title, line and foot words
 * @param brand - the brand
 * @returns the card
 */
function iconCard(
  parts: { background: string; icon: string; kickerText: string; title: string; line: string; foot: string },
  brand: CardBrand,
): CardNode {
  // Dark words on a light colour, white on a dark one (the landing page's theme may be either).
  const isLight = isLightColour(parts.background);
  const textColour = isLight ? cardColours.ink : cardColours.white;
  const top: CardNode[] = [kicker(parts.kickerText), cardTitle(parts.title, textColour)];
  if (parts.line !== '') top.push(twoLines(parts.line, isLight ? cardColours.body : cardColours.white));
  return cardFrame(parts.background, textColour, [
    iconCircle(parts.icon),
    wordsColumn(top, cardFoot(parts.foot, brand, !isLight), FACE_SIZE),
  ]);
}

/**
 * A help page's card (board P05, lilac): "Help", the page's title and its first words.
 *
 * @param details - the help page's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function helpCard(details: HelpCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const { title, line } = helpWords(details);
  const kickerText = cardWords.card.help;
  return iconCard({ background: cardColours.lilac, icon: icons.help, kickerText, title, line, foot: '' }, brand);
}

/**
 * A writing guide's card (board P05, pink): "Writing guide · 6 min", the title, its summary and
 * its area at the foot.
 *
 * @param details - the guide's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function guideCard(details: GuideCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const { title, line } = guideWords(details);
  const minutes = guideMinutes(details);
  const kickerText = minutes === null ? cardWords.card.guide : fillIn(cardWords.card.guideMinutes, { minutes });
  const foot = details.area ?? '';
  return iconCard({ background: cardColours.pink, icon: icons.guide, kickerText, title, line, foot }, brand);
}

/**
 * The colour of a landing page's card: its theme's colour from the cover palette, plum when the
 * theme isn't one of them (as server/landing-preview.ts picks the plain square today).
 *
 * @param theme - the page's theme, as stored
 * @returns the colour
 */
export function landingCardColour(theme: unknown): string {
  const palette: Record<string, string> = linkPreviewPalette;
  const wanted = typeof theme === 'string' ? palette[theme] : undefined;
  return wanted ?? linkPreviewPalette.plum;
}

/**
 * A landing page's card (board P05, the page's own colour): the kind of page, the hero's title
 * and the page's description.
 *
 * @param details - the landing page's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function landingCard(details: LandingCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const { title, line } = landingWords(details);
  const kickerText = cardWords.card.landingKinds[details.page_type] ?? '';
  const background = landingCardColour(details.theme);
  return iconCard({ background, icon: icons[details.page_type], kickerText, title, line, foot: '' }, brand);
}

/**
 * The button drawn on the sign-up and invite cards (board .lp-cta). A picture, not a link: the
 * whole card is the link in a chat.
 *
 * @param label - its words
 * @param colours - its fill and words' colour
 * @returns the button
 */
function callButton(label: string, colours: { fill: string; text: string }): CardNode {
  return box(
    {
      alignSelf: 'flex-start',
      alignItems: 'center',
      height: 76,
      marginTop: 12,
      padding: '0 40px',
      borderRadius: 16,
      background: colours.fill,
      color: colours.text,
      fontWeight: 600,
      fontSize: 30,
    },
    label,
  );
}

/**
 * The sign-up page's card (board P05, raspberry): "Join free", the site's headline and the
 * button. No offer line (see the file header).
 *
 * @param details - the home page's words
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function joinCard(details: JoinCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const top: CardNode[] = [
    kicker(cardWords.card.joinFree),
    cardTitle(homeHeadline(details.home), cardColours.white),
    callButton(cardWords.card.joinFree, { fill: cardColours.white, text: RASPBERRY }),
  ];
  return cardFrame(RASPBERRY, cardColours.white, [wordsColumn(top, cardFoot('', brand, true), 0)]);
}

/**
 * An invite link's card (board P05, deep plum): "An invitation", "Come and read and write on
 * <site>." and the button. No offer line (see the file header).
 *
 * @param cardWords - the words of the card's language (the details hold only the language)
 * @param brand - the brand
 * @returns the card
 */
export function inviteCard(cardWords: CardWords, brand: CardBrand): CardNode {
  const { card } = cardWords;
  const top: CardNode[] = [
    kicker(card.invitation),
    cardTitle(fillIn(card.inviteTitle, { site: brand.name }), cardColours.white),
    callButton(card.acceptInvitation, { fill: RASPBERRY, text: cardColours.white }),
  ];
  return cardFrame(cardColours.ink, cardColours.white, [wordsColumn(top, cardFoot('', brand, true), 0)]);
}

/**
 * The drawing for one of the website's cards.
 *
 * @param details - what the card shows
 * @param cardWords - the words of the card's language
 * @param brand - the brand
 * @returns the card's tree
 */
export function websiteCardTree(details: WebsiteCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  switch (details.kind) {
    case 'site':
      return siteCard(details, cardWords, brand);
    case 'join':
      return joinCard(details, cardWords, brand);
    case 'invite':
      return inviteCard(cardWords, brand);
    case 'help':
      return helpCard(details, cardWords, brand);
    case 'guide':
      return guideCard(details, cardWords, brand);
    default:
      return landingCard(details, cardWords, brand);
  }
}

/**
 * The headline as the end of a sentence after a colon: its first letter small unless the word is
 * all capitals or a single letter ("Read and write…" → "read and write…").
 *
 * @param headline - the home page's headline
 * @param language - the card's language
 * @returns the words
 */
function afterColon(headline: string, language: string): string {
  const firstWord = headline.split(' ')[0] ?? '';
  if (firstWord.length < 2 || firstWord === firstWord.toLocaleUpperCase(language)) return headline;
  return `${headline.charAt(0).toLocaleLowerCase(language)}${headline.slice(1)}`;
}

/**
 * A title without the full stop or ellipsis it ends with, so the alt text's own ending follows it
 * cleanly ("A home for writing." → "A home for writing on Example.", not "writing. on Example.").
 *
 * @param title - a page's title
 * @returns the title
 */
function withoutEndStop(title: string): string {
  return title.replace(/[.…]+$/u, '');
}

/**
 * The alt text of one of the website's cards (board P05, "Alt text" lines).
 *
 * @param details - what the card shows
 * @param cardWords - the words of the card's language
 * @param siteName - the product name
 * @returns the alt text
 */
export function websiteCardAltText(details: WebsiteCardDetails, cardWords: CardWords, siteName: string): string {
  const { alt } = cardWords;
  switch (details.kind) {
    case 'site':
      return fillIn(alt.site, { site: siteName, headline: afterColon(homeHeadline(details.home), details.language) });
    case 'join':
      return fillIn(alt.join, { site: siteName, headline: afterColon(homeHeadline(details.home), details.language) });
    case 'invite':
      return fillIn(alt.invite, { site: siteName });
    case 'help':
      return fillIn(alt.help, { title: withoutEndStop(helpWords(details).title), site: siteName });
    case 'guide':
      return fillIn(alt.guide, { title: withoutEndStop(guideWords(details).title), site: siteName });
    default:
      return fillIn(alt.landing, { title: withoutEndStop(landingWords(details).title), site: siteName });
  }
}
