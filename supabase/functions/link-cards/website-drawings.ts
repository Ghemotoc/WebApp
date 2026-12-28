/**
 * The card drawings of NEWLOOK-13b part 3 (board P05): the site's own card (also the fallback for
 * any page without one), a help page (lilac), a writing guide (pink), a landing page (its theme's
 * colour), the sign-up page (raspberry, a call to join) and an invite link (deep plum), with each
 * card's alt text (P07: every card has one).
 *
 * The rules these drawings keep:
 * - No card carries an offer or plan line (Robert, 12 Dec 2026, 16:31 UTC: the sign-up card drops
 *   "Join by 31 January: Pro free for 12 months"); public copy never says "No card needed" and
 *   never names a minimum age (Robert, 10 Dec 2026), and offers change, so a picture would go stale.
 * - The home page's headline takes one sentence a line on the site and sign-up cards ("Read
 *   more." / "Write more." / "Talk about it.", Robert, 12 Dec 2026; canvas Version 88).
 * - P07: a card's words are the page's own (website-words.ts); nothing a member wrote.
 * Who calls it: drawings.ts (cardTreeFor, cardAltText). What it calls: the pieces in
 * card-parts.ts, the words in website-words.ts and the shared helpers in cards.ts.
 */
import {
  bigCat,
  cardFoot,
  cardFrame,
  coverStack,
  FACE_SIZE,
  iconCircle,
  RASPBERRY,
  stackWidthOf,
  storyCover,
  withoutEndStop,
  wordsColumn,
  wordsWidthBeside,
} from './card-parts.ts';
import {
  canDrawCard,
  cardColours,
  fillIn,
  isLightColour,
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
import { fittedTop, type TopPart } from './top-fit.ts';
import { guideMinutes, guideWords, helpWords, homeHeadline, homeHeadlineLines, landingWords } from './website-words.ts';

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
 * The site card's two classics, overlapping (board .lp-stack, Version 48). A classic whose words
 * the fonts can't draw is left out; with no cover left the words take the whole card.
 *
 * @param details - the site card's details
 * @returns the covers, or null for none
 */
function siteCovers(details: SiteCardDetails): { stack: CardNode; width: number } | null {
  const drawable = (details.covers ?? []).filter((cover) => canDrawCard(cover)).slice(0, 2);
  if (drawable.length === 0) return null;
  const stack = coverStack(drawable.map((cover) => ({ ...storyCover(cover), classicAuthor: null })));
  return { stack, width: stackWidthOf(drawable.length) };
}

/**
 * The site's own card (board P05 "Home", canvas Version 88): two classics overlapping on the left,
 * the home page's headline (one sentence a line) and Join free. The cat in the corner is the brand, so no wordmark.
 *
 * @param details - the home page's words and the covers
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function siteCard(details: SiteCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const covers = siteCovers(details);
  // One cover alone takes only its own width, so the words sit beside it (Mac job BT).
  const leftWidth = covers === null ? 0 : covers.width;
  const headline: TopPart = { kind: 'headline', lines: homeHeadlineLines(details.home), colour: cardColours.ink, start: 'sentence' };
  const top = fittedTop([headline], wordsWidthBeside(leftWidth), true);
  const foot = cardFoot(cardWords.card.joinFree, '', false, wordsWidthBeside(leftWidth));
  const column = wordsColumn(top, foot, leftWidth);
  const parts = covers === null ? [column] : [covers.stack, column];
  return cardFrame(cardColours.white, cardColours.ink, parts, bigCat(brand, false));
}

/**
 * A card with an icon circle on the left (board P05 help, guide and landing cards, Version 48):
 * kicker, title, one line, then its call to action. A page's title keeps every word (S1-E18-41).
 *
 * @param parts - the colour, icon, kicker (an empty text for none), title, line and the call to action's words
 * @param brand - the brand
 * @returns the card
 */
function iconCard(
  parts: { background: string; icon: string; kickerText: string; title: string; line: string; action: string },
  brand: CardBrand,
): CardNode {
  // Dark words on a light colour, white on a dark one (the landing page's theme may be either).
  const isLight = isLightColour(parts.background);
  const textColour = isLight ? cardColours.ink : cardColours.white;
  const lineColour = isLight ? cardColours.body : cardColours.white;
  // Version 96: kicker, title and line fit together; the line drops before the title loses room.
  const wanted: TopPart[] = [
    { kind: 'title', text: parts.title, colour: textColour, keepsEveryWord: true },
  ];
  if (parts.kickerText !== '') wanted.unshift({ kind: 'kicker', text: parts.kickerText });
  if (parts.line !== '') wanted.push({ kind: 'line', text: parts.line, colour: lineColour });
  const top = fittedTop(wanted, wordsWidthBeside(FACE_SIZE), true);
  const isOnRaspberry = parts.background.toUpperCase() === RASPBERRY;
  const foot = cardFoot(parts.action, '', isOnRaspberry, wordsWidthBeside(FACE_SIZE));
  return cardFrame(
    parts.background,
    textColour,
    [iconCircle(parts.icon), wordsColumn(top, foot, FACE_SIZE)],
    bigCat(brand, !isLight),
  );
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
  const action = cardWords.card.actions.readAnswers;
  return iconCard({ background: cardColours.lilac, icon: icons.help, kickerText, title, line, action }, brand);
}

/**
 * A writing guide's card (board P05, pink, Version 48): "Writing guide · 6 min", the title, its
 * summary and Read guide.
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
  const action = cardWords.card.actions.readGuide;
  return iconCard({ background: cardColours.pink, icon: icons.guide, kickerText, title, line, action }, brand);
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
 * and the page's description. An information page shows no kind: "Information" above its title
 * said nothing (S1-E18-41; Robert, 14 Dec 2026: no small labels above a heading).
 *
 * @param details - the landing page's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function landingCard(details: LandingCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const { title, line } = landingWords(details);
  const isInformation = details.page_type === 'information';
  const kickerText = isInformation ? '' : (cardWords.card.landingKinds[details.page_type] ?? '');
  const background = landingCardColour(details.theme);
  const action = cardWords.card.actions.landing[details.page_type] ?? cardWords.card.actions.landing.information ?? '';
  return iconCard({ background, icon: icons[details.page_type], kickerText, title, line, action }, brand);
}

/**
 * The sign-up page's card (board P05, raspberry, Version 88): the site's headline, one sentence a
 * line, and Join free, white on the raspberry. No offer line (see the file header).
 *
 * @param details - the home page's words
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function joinCard(details: JoinCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const headline: TopPart = { kind: 'headline', lines: homeHeadlineLines(details.home), colour: cardColours.white, start: 'sentence' };
  const top = fittedTop([headline], wordsWidthBeside(0), true);
  const foot = cardFoot(cardWords.card.joinFree, '', true, wordsWidthBeside(0));
  return cardFrame(RASPBERRY, cardColours.white, [wordsColumn(top, foot, 0)], bigCat(brand, true));
}

/**
 * An invite link's card (board P05, deep plum, Version 88): "Invitation", "Read and write on
 * <site>.", "A member invited you to join." and Accept invitation. No offer line (see the file
 * header). The invite link's head asks for the card in the inviter's language (server/join-head.ts).
 *
 * @param cardWords - the words of the card's language (the details hold only the language)
 * @param brand - the brand
 * @returns the card
 */
export function inviteCard(cardWords: CardWords, brand: CardBrand): CardNode {
  const { card } = cardWords;
  const top = fittedTop(
    [
      { kind: 'kicker', text: card.invitation },
      { kind: 'title', text: fillIn(card.inviteTitle, { site: brand.name }), colour: cardColours.white },
      { kind: 'line', text: card.inviteLine, colour: cardColours.white },
    ],
    wordsWidthBeside(0),
    true,
  );
  const foot = cardFoot(card.acceptInvitation, '');
  return cardFrame(cardColours.ink, cardColours.white, [wordsColumn(top, foot, 0)], bigCat(brand, true));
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
 * One word with its first letter small unless the word is all capitals or a single letter
 * ("Read" → "read", "UK" stays).
 *
 * @param word - the word
 * @param language - the card's language
 * @returns the word
 */
function smallFirstLetter(word: string, language: string): string {
  if (word.length < 2 || word === word.toLocaleUpperCase(language)) return word;
  return `${word.charAt(0).toLocaleLowerCase(language)}${word.slice(1)}`;
}

/**
 * One sentence with its first letter small (smallFirstLetter() on its first word).
 *
 * @param sentence - the sentence
 * @param language - the card's language
 * @returns the sentence
 */
function withSmallStart(sentence: string, language: string): string {
  const [firstWord = '', ...rest] = sentence.split(' ');
  return [smallFirstLetter(firstWord, language), ...rest].join(' ');
}

/**
 * The headline as the end of a sentence after a colon: its first letter small, and short
 * sentences joined into one with commas ("Read more. Write more. Talk about it." → "read more,
 * write more, talk about it.", board P05 alt text, canvas Version 57).
 *
 * @param headline - the home page's headline
 * @param language - the card's language
 * @returns the words
 */
function afterColon(headline: string, language: string): string {
  const sentences = headline.split(/(?<=[.!?])\s+/u).filter((sentence) => sentence !== '');
  if (sentences.length < 2) return withSmallStart(headline, language);
  // Every sentence but the last loses its full stop, so the commas read as one list.
  const parts = sentences.map((sentence, index) => {
    const small = withSmallStart(sentence, language);
    return index === sentences.length - 1 ? small : small.replace(/[.!?]$/u, '');
  });
  return parts.join(', ');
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
