/**
 * The words the website's link cards show (NEWLOOK-13b part 3, board P05): the site's headline
 * and introduction, a help page's or guide's title and first lines, a landing page's hero.
 *
 * The words are the page's own, read the same way the page's head reads them
 * (src/lib/searchWords.ts): staff's search description wins over the first lines, but the card's
 * title is the page's own title (a search title is written for search engines, not for people
 * reading a link in a chat). CMS values may hold anything, so every field goes through textOf().
 * P05: the sign-up and invite cards carry no offer line ("Pro is free for 12 months" and
 * "No card needed" stay off: public copy never says "No card needed", Robert, 10 Dec 2026).
 *
 * Who calls it: cards.ts (canDrawCard, through websiteCardTexts) and website-drawings.ts.
 * What it calls: the helpers in src/lib/searchWords.ts, which import nothing, so Deno can read them.
 */
import {
  landingPageWords,
  plainWordsOf,
  shortenedAtWord,
  textOf,
  websitePageWords,
  withSearchFields,
} from '../../../src/lib/searchWords.ts';

import type {
  GuideCardDetails,
  HelpCardDetails,
  HomeWords,
  LandingCardDetails,
  WebsiteCardDetails,
} from './cards.ts';

/** The longest line under a card's title; the drawing stops it after two lines anyway. */
const CARD_LINE_LONGEST = 160;

/** A card's title and the line under it. */
export interface TitleAndLine {
  title: string;
  /** Empty when the page has no words for it. */
  line: string;
}

/**
 * The home page's headline as one line of words ("Read more. Write more." + "Talk about it.",
 * canvas Version 57).
 *
 * @param home - the home page's words
 * @returns the headline
 */
export function homeHeadline(home: HomeWords): string {
  return homeHeadlineLines(home).join(' ');
}

/**
 * The home page's headline in the page's own two lines, empty ones left out, so a card can break
 * where the page does ("Read more. Write more." / "Talk about it.", canvas Version 57).
 *
 * @param home - the home page's words
 * @returns the lines
 */
export function homeHeadlineLines(home: HomeWords): string[] {
  return [textOf(home.headlineFirst).trim(), textOf(home.headlineSecond).trim()].filter((line) => line !== '');
}

/**
 * The home page's introduction, plain and short.
 *
 * @param home - the home page's words
 * @returns the line
 */
export function homeLede(home: HomeWords): string {
  return shortenedAtWord(plainWordsOf(textOf(home.lede)), CARD_LINE_LONGEST);
}

/**
 * A help page's title and line: its own title, then staff's search description or the page's
 * first words (websitePageWords(), as the page's head reads them).
 *
 * @param details - the help page's details
 * @returns the title and line
 */
export function helpWords(details: HelpCardDetails): TitleAndLine {
  const title = textOf(details.title);
  const pageWords = websitePageWords('help_page', { title, body: details.body, search: details.search });
  return { title, line: shortenedAtWord(pageWords.description, CARD_LINE_LONGEST) };
}

/**
 * A guide's title and line: its own title, then its summary, or staff's search description when
 * it has none.
 *
 * @param details - the guide's details
 * @returns the title and line
 */
export function guideWords(details: GuideCardDetails): TitleAndLine {
  const title = textOf(details.title);
  const summary = textOf(details.summary);
  const line = summary === '' ? withSearchFields(details.search, { title, description: '' }).description : summary;
  return { title, line: shortenedAtWord(plainWordsOf(line), CARD_LINE_LONGEST) };
}

/**
 * A guide's reading time in whole minutes, or null when the guide gives none.
 *
 * @param details - the guide's details
 * @returns the minutes
 */
export function guideMinutes(details: GuideCardDetails): number | null {
  const minutes = typeof details.minutes === 'number' ? details.minutes : Number.parseInt(textOf(details.minutes), 10);
  return Number.isFinite(minutes) && minutes > 0 ? Math.round(minutes) : null;
}

/**
 * A landing page's title and line in the card's language: the hero's title (the English one when
 * the hero has none in that language, else the Romanian one, as the page itself does) with its
 * colored end ("Every story starts" + "tangled.", S1-E18-41), then staff's search description or the
 * hero's introduction (landingPageWords()).
 *
 * @param details - the landing page's details
 * @returns the title and line
 */
export function landingWords(details: LandingCardDetails): TitleAndLine {
  const { hero } = details;
  const heroWords = [hero[details.language], hero.en, hero.ro].find((words) => textOf(words?.title) !== '');
  const content = { blocks: [{ kind: 'hero', ...hero }], search: details.search ?? {} };
  const pageWords = landingPageWords(content, details.language);
  const title = [textOf(heroWords?.title), textOf(heroWords?.title_accent)].filter((part) => part !== '').join(' ');
  return { title, line: shortenedAtWord(pageWords.description, CARD_LINE_LONGEST) };
}

/**
 * Every word a website card draws from its details, for canDrawCard(). A cover on the site card
 * that can't be drawn is left off the card, not a reason to drop the card, so covers aren't here.
 *
 * @param details - what the card shows
 * @returns the texts
 */
export function websiteCardTexts(details: WebsiteCardDetails): string[] {
  switch (details.kind) {
    case 'site':
      return [homeHeadline(details.home), homeLede(details.home)];
    case 'join':
      return [homeHeadline(details.home)];
    case 'help':
      return Object.values(helpWords(details));
    case 'guide':
      return [...Object.values(guideWords(details)), details.area ?? ''];
    case 'landing':
      return Object.values(landingWords(details));
    default:
      return [];
  }
}
