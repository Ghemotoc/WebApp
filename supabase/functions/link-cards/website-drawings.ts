/**
 * The link pictures of the website's own pages (board P05; new look S1-E18-65, Robert, 2 January 2027): the
 * home page, sign-up, a help page, a writing guide and a landing page, each in the color of its page, and an
 * invite link on deep plum. Each has an alt text (P07).
 *
 * The rules these drawings keep:
 * - No picture carries an offer or a plan (Robert, 12 Dec 2026), and none says "No card needed" or names a
 *   minimum age (Robert, 10 Dec 2026). Offers change, so a picture would go stale.
 * - The words are the page's own (page-content.ts). Nothing a member wrote stands here.
 * - A line or a piece with letters that the fonts lack is left out. A title with such letters stops the
 *   picture (can-draw.ts).
 * Who calls it: drawings.ts (cardTreeFor, cardAltText) and can-draw.ts (websiteCardTexts). What it calls:
 * page-content.ts for what a page shows, quote-marks.ts for its quotation marks, page-card.ts for its drawing and card-parts.ts for the invitation.
 */
import { bigCat, cardFoot, cardFrame, withoutEndStop, wordsColumn, wordsWidthBeside } from './card-parts.ts';
import { cardColours, fillIn, type CardBrand, type CardNode, type CardWords, type HomeWords, type WebsiteCardDetails } from './cards.ts';
import { fontsHold } from './drawable-signs.ts';
import { pageCardTree, type PageCard } from './page-card.ts';
import { guidePageCard, helpPageCard, homePageCard, landingPageCard } from './page-content.ts';
import { pieceTexts } from './page-pieces.ts';
import { withCurlyMarksInside } from './quote-marks.ts';
import { fittedTop } from './top-fit.ts';
import { textOf } from '../../../src/lib/searchWords.ts';

/** The website's pages that have a picture of the new look: every one but the invitation. */
type PageDetails = Exclude<WebsiteCardDetails, { kind: 'invite' }>;

/**
 * What a page's picture shows.
 *
 * @param details - the page
 * @param cardWords - the words of the picture's language
 * @param siteName - the site's name
 * @returns the picture's parts; a line or piece that the fonts can't draw is left out
 */
export function pageCardOf(details: PageDetails, cardWords: CardWords, siteName: string): PageCard {
  const { look, ...texts } = wholePageCard(details, cardWords, siteName);
  const card = withCurlyMarksInside(texts, details.language);
  return {
    ...card,
    look,
    line: fontsHold(card.line) ? card.line : '',
    piece: card.piece !== null && pieceTexts(card.piece).every(fontsHold) ? card.piece : null,
  };
}

/** The same picture before its letters are checked. */
function wholePageCard(details: PageDetails, cardWords: CardWords, siteName: string): PageCard {
  switch (details.kind) {
    case 'help':
      return helpPageCard(details, cardWords, siteName);
    case 'guide':
      return guidePageCard(details, cardWords, siteName);
    case 'landing':
      return landingPageCard(details, cardWords, siteName);
    default:
      return homePageCard(details.home, cardWords);
  }
}

/**
 * The words without which a website page has no picture: its title.
 *
 * @param details - the page
 * @returns the texts
 */
export function websiteCardTexts(details: WebsiteCardDetails): string[] {
  switch (details.kind) {
    case 'invite':
      return [];
    case 'site':
    case 'join':
      return [homeHeadline(details.home)];
    case 'landing':
      return [details.hero[details.language], details.hero.en, details.hero.ro].map((words) =>
        `${textOf(words?.title)} ${textOf(words?.title_accent)} ${textOf(words?.button_label)}`);
    default:
      return [textOf(details.title)];
  }
}

/**
 * The home page's headline as one line of words ("Read more. Write more." + "Talk about it.").
 *
 * @param home - the home page's words
 * @returns the headline
 */
function homeHeadline(home: HomeWords): string {
  return [textOf(home.headlineFirst), textOf(home.headlineSecond)].filter((line) => line !== '').join(' ');
}

/**
 * An invite link's card (board P05, deep plum, Version 88): "Read and write on <site>.", "A member invited you to join." and Accept invitation. No offer line (see the file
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
 * The drawing for one of the website's pages.
 *
 * @param details - what the picture shows
 * @param cardWords - the words of the picture's language
 * @param brand - the brand
 * @returns the picture's tree
 */
export function websiteCardTree(details: WebsiteCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  if (details.kind === 'invite') return inviteCard(cardWords, brand);
  return pageCardTree(pageCardOf(details, cardWords, brand.name), brand);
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
  if (details.kind === 'invite') return fillIn(alt.invite, { site: siteName });
  if (details.kind === 'site' || details.kind === 'join') {
    const headline = afterColon(homeHeadline(details.home), details.language);
    return fillIn(alt[details.kind], { site: siteName, headline });
  }
  const { title, titleAccent } = pageCardOf(details, cardWords, siteName);
  const wholeTitle = [...title, titleAccent].filter((part) => part !== '').join(' ');
  return fillIn(alt[details.kind], { title: withoutEndStop(wholeTitle), site: siteName });
}
