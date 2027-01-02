/**
 * The link preview cards' drawings: what each 1200 × 630 card holds, as a tree of boxes and
 * words that the drawing library (satori and resvg, vendor/drawing.js) turns into a PNG (NEWLOOK-13b,
 * boards P02 story, P03 writer and classic, P07 rules).
 *
 * Why plain trees: the drawing itself only runs in the Edge Function (Deno), but what goes on a
 * card, in which colour and size, is checked by unit tests in Node. So this file builds plain
 * objects ({ type, props }) and never imports the drawing library.
 *
 * The P07 rules this file keeps (the database keeps the rest, link_card_*_details()):
 * - an Adult story with sexual content or nudity, or an Erotica genre, draws the plain cover
 *   (Robert, 11 Dec 2026; every other story shows its cover's colour);
 * - an Adult story adds "For mature readers";
 * - a writer card shows no likes, reads or followers (numbers that move fast);
 * - every card has alt text.
 * Who calls it: worker.ts (cardTreeFor, cardAltText). What it calls: the cover palette in
 * server/link-preview-palette.ts, the website cards' words in website-words.ts and the fonts' signs in
 * drawable-signs.ts.
 */
import { anthemCoverColourName } from '../../../server/anthem-cover-colours.ts';
import { linkPreviewPalette } from '../../../server/link-preview-palette.ts';

import { fontsHold } from './drawable-signs.ts';
import { websiteCardTexts } from './website-words.ts';

import type { CoverPicture } from './cover-picture.ts';

import type { InterfaceLanguage } from '../../../src/schemas/interfaceLanguages.ts';

/**
 * The language of a card's own words: any language of the site (S1-E18-36), as
 * link_card_language() gives it.
 */
export type CardLanguage = InterfaceLanguage;

/** The card's size in pixels (board P07: Facebook's large card, 1.91:1). */
export const CARD_WIDTH = 1200;
export const CARD_HEIGHT = 630;

/** The colours the P boards use (design/boards/newlook/kit/ag.css, .lpc and .lp-*). */
export const cardColours = {
  ink: '#2A0E33',
  body: '#33283A',
  white: '#FFFFFF',
  lilac: '#F6F1FB',
  sky: '#B4E8FF',
  green: '#D9F2DF',
  pink: '#FFD3F0',
  label: '#FFFDF8',
  box: '#F4F0EC',
  line: '#E4DCD3',
} as const;

/** A story's details as link_card_story_details() gives them. */
export interface StoryCardDetails {
  kind: 'story' | 'classic';
  language: CardLanguage;
  title: string;
  writer: string;
  blurb: string | null;
  rating: 'all_ages' | '13_plus' | '16_plus' | '18_plus';
  category_slug: string | null;
  genre: string | null;
  completion: 'ongoing' | 'completed';
  chapter_count: number;
  year: number | null;
  /** The start of a classic's first chapter, for its quote (canvas Version 49); null for a story. */
  opening?: string | null;
  /**
   * A classic published as a historical document (HISTDOC-1, board B25): its card says
   * "Historical document · Adult", quotes nothing and draws the plain cover. Older details leave it out.
   */
  historical_document?: boolean;
  /**
   * plain: the cover is drawn plain, never in its colour (an Adult story with sexual content or
   * nudity, or an Erotica genre; Robert, 11 Dec 2026). Older details leave it out.
   */
  cover: {
    kind: string;
    background: string | null;
    style: string | null;
    plain?: boolean;
    /** An official national anthem's country code (ANTHEM-FLAGS-1); missing on older details. */
    anthem_flag?: string | null;
    /**
     * The writer's uploaded cover in the covers bucket (S1-E18-61). The database sends it only when a
     * visitor may see the picture, never for a plain or hidden cover.
     */
    picture?: string;
    /** That cover, read and ready to draw. The worker adds it; without it the automatic cover is drawn. */
    own?: CoverPicture;
  };
}

/** A writer's details as link_card_writer_details() gives them. */
export interface WriterCardDetails {
  kind: 'writer';
  language: CardLanguage;
  name: string;
  line: string | null;
  story_count: number;
  chapter_count: number;
}

/** A chapter's details as link_card_chapter_details() gives them (13b-2, board P02). */
export interface ChapterCardDetails {
  kind: 'chapter';
  language: CardLanguage;
  story_title: string;
  writer: string;
  genre: string | null;
  rating: StoryCardDetails['rating'];
  cover: StoryCardDetails['cover'];
  /** prologue, epilogue, … or chapter (chapter_kinds()). */
  chapter_kind: string;
  /** The number among chapters of the kind "chapter", or null for any other kind. */
  kind_number: number | null;
  /** "of N": the marked last chapter's number, or null while none is marked (CALM-6). */
  last_kind_number: number | null;
  is_poem: boolean;
  title: string | null;
  /** The reading time. The card doesn't show it since S1-E18-60. */
  minutes: number;
}

/**
 * A public space's details as link_card_space_details() gives them (board P04, green). No
 * description since Version 97: it goes into the page's og:description instead of the card.
 */
export interface SpaceCardDetails {
  kind: 'space';
  language: CardLanguage;
  name: string;
  posting: 'anyone' | 'members';
}

/** A thread's details as link_card_thread_details() gives them (board P04, green). */
export interface ThreadCardDetails {
  kind: 'thread';
  language: CardLanguage;
  title: string;
  space_name: string;
}

/** A card that names nothing: a private space or a class (board P04). */
export interface NoNameCardDetails {
  kind: 'private_space' | 'class';
  language: CardLanguage;
}

/**
 * The home page's words as link_card_home_words() gives them: the live home page's content
 * fields, as stored (CMS values may be anything, so they are read with textOf()).
 */
export interface HomeWords {
  headlineFirst?: unknown;
  headlineSecond?: unknown;
  lede?: unknown;
  search?: unknown;
}

/** The site's own card (board P05 "Home"): the home page's words and two classics' covers. */
export interface SiteCardDetails {
  kind: 'site';
  language: CardLanguage;
  home: HomeWords;
  /** Up to two Everyone classics' details, as link_card_story_details() gives them. */
  covers: StoryCardDetails[] | null;
}

/** The sign-up page's card (board P05, raspberry): a call to join, with no offer line. */
export interface JoinCardDetails {
  kind: 'join';
  language: CardLanguage;
  home: HomeWords;
}

/** An invite link's card (board P05, deep plum): the invitation, with no offer line. */
export interface InviteCardDetails {
  kind: 'invite';
  language: CardLanguage;
}

/** A help page's card (board P05, lilac), from its live version (link_card_help_details()). */
export interface HelpCardDetails {
  kind: 'help';
  language: CardLanguage;
  title: unknown;
  /** The page's first 1,200 characters of Markdown. */
  body: string;
  search: unknown;
}

/** A writing guide's card (board P05, pink), from its live version (link_card_guide_details()). */
export interface GuideCardDetails {
  kind: 'guide';
  language: CardLanguage;
  title: unknown;
  summary: unknown;
  minutes: unknown;
  search: unknown;
  /** The guide's area's live title, or null. */
  area: string | null;
}

/** A landing page's card in one language (board P05, the page's own colour). */
export interface LandingCardDetails {
  kind: 'landing';
  language: CardLanguage;
  page_type: 'contest' | 'campaign' | 'information';
  theme: unknown;
  /** The hero's words in Romanian and English, and in the card's own language when it is another. */
  hero: Partial<Record<CardLanguage, { title?: unknown; title_accent?: unknown; intro?: unknown } | null>>;
  search: ({ hidden?: unknown } & Partial<Record<CardLanguage, unknown>>) | null;
}

/** The website's cards (13b part 3, board P05). */
export type WebsiteCardDetails =
  | SiteCardDetails
  | JoinCardDetails
  | InviteCardDetails
  | HelpCardDetails
  | GuideCardDetails
  | LandingCardDetails;

/** What one card shows. */
export type CardDetails =
  | StoryCardDetails
  | WriterCardDetails
  | ChapterCardDetails
  | SpaceCardDetails
  | ThreadCardDetails
  | NoNameCardDetails
  | WebsiteCardDetails;

/** The card words of one language (src/locales/<language>/linkCards.json). */
export interface CardWords {
  card: {
    chapters_one: string;
    chapters_few: string;
    chapters_other: string;
    stories_one: string;
    stories_few: string;
    stories_other: string;
    ongoing: string;
    completed: string;
    forMatureReaders: string;
    historicalDocument: string;
    adult: string;
    classic: string;
    publicDomain: string;
    categories: Record<string, string>;
    chapterNumbered: string;
    chapterOf: string;
    poemNumbered: string;
    poemOf: string;
    chapterKinds: Record<string, string>;
    minutes_one: string;
    minutes_few: string;
    minutes_other: string;
    storyBy: string;
    by: string;
    threadIn: string;
    membersPost: string;
    anyonePosts: string;
    privateSpaceTitle: string;
    privateSpaceLine: string;
    classTitle: string;
    classLine: string;
    joinFree: string;
    inviteTitle: string;
    /** The line under the invite card's title: "A member invited you to join." (Version 88). */
    inviteLine: string;
    acceptInvitation: string;
    /** The one call to action on every card (canvas Version 48). */
    actions: {
      startReading: string;
      readChapter: string;
      seeStories: string;
      readFree: string;
      openSpace: string;
      joinTalk: string;
      logInToOpen: string;
      joinClass: string;
      readAnswers: string;
      readGuide: string;
      landing: Record<string, string>;
    };
  };
  alt: {
    story: string;
    matureStory: string;
    classic: string;
    classicQuote: string;
    writer: string;
    chapter: string;
    untitledChapter: string;
    space: string;
    thread: string;
    privateSpace: string;
    class: string;
    site: string;
    help: string;
    guide: string;
    landing: string;
    join: string;
    invite: string;
  };
}

/** The card words of every language of the site (card-words.ts). */
export type CardWordsByLanguage = Record<CardLanguage, CardWords>;

/** The brand the card carries: read from the Edge Function's secrets, never written in code. */
export interface CardBrand {
  /** The product name, from the BRAND_NAME secret. */
  name: string;
  /**
   * The quiet cat, drawn big and cropped by a card's bottom-right corner behind the words, for
   * light cards and dark ones (canvas Version 47, Robert, 11 Dec 2026), as data: addresses.
   */
  mark: string;
  markOnDark: string;
}

/** One box or picture of a drawing, in the shape satori reads. */
export interface CardNode {
  type: 'div' | 'img';
  props: {
    style?: Record<string, string | number>;
    children?: CardChild | CardChild[];
    src?: string;
    width?: number;
    height?: number;
  };
}

/** What a box may hold: more boxes, or words. */
export type CardChild = CardNode | string;

/**
 * A box with a style and what it holds.
 *
 * @param style - the box's CSS, as satori reads it (flexbox only)
 * @param children - what goes inside
 * @returns the box
 */
export function box(style: Record<string, string | number>, children?: CardChild | CardChild[]): CardNode {
  // Satori draws a box with more than one child only when it is a flex box.
  return { type: 'div', props: { style: { display: 'flex', ...style }, children } };
}

/**
 * Words in one style. A paragraph that may run on is a block, so it can stop after some lines.
 *
 * @param style - the words' CSS
 * @param words - the text
 * @returns the box holding the words
 */
export function words(style: Record<string, string | number>, text: string): CardNode {
  return { type: 'div', props: { style: { display: 'block', ...style }, children: text } };
}

/**
 * Fills in a "{{name}}" style template.
 *
 * @param template - the text from the locale file
 * @param values - the values for its placeholders
 * @returns the text
 */
export function fillIn(template: string, values: Record<string, string | number>): string {
  let text = template;
  for (const [name, value] of Object.entries(values)) {
    text = text.split(`{{${name}}}`).join(String(value));
  }
  return text;
}

/**
 * A counted phrase ("15 chapters", "20 de capitole") by the language's plural rules.
 *
 * @param language - the card's language
 * @param forms - the one, few and other forms
 * @param count - the number
 * @returns the phrase
 */
export function countPhrase(
  language: string,
  forms: { one: string; few: string; other: string },
  count: number,
): string {
  const form = new Intl.PluralRules(language).select(count);
  if (form === 'one') return fillIn(forms.one, { count });
  if (form === 'few') return fillIn(forms.few, { count });
  return fillIn(forms.other, { count });
}

/**
 * The chapter count in the card's words.
 *
 * @param details - the card's details
 * @param cardWords - the card's words
 * @returns "15 chapters"
 */
export function chaptersPhrase(details: StoryCardDetails | WriterCardDetails, cardWords: CardWords): string {
  const { chapters_one: one, chapters_few: few, chapters_other: other } = cardWords.card;
  return countPhrase(details.language, { one, few, other }, details.chapter_count);
}

/**
 * The story count in the card's words.
 *
 * @param details - a writer's details
 * @param cardWords - the card's words
 * @returns "3 stories"
 */
export function storiesPhrase(details: WriterCardDetails, cardWords: CardWords): string {
  const { stories_one: one, stories_few: few, stories_other: other } = cardWords.card;
  return countPhrase(details.language, { one, few, other }, details.story_count);
}

/**
 * True when dark words read better than white ones on a colour (its relative luminance, WCAG).
 *
 * @param hex - a colour as #RRGGBB
 * @returns true for a light colour
 */
export function isLightColour(hex: string): boolean {
  const channels = [1, 3, 5].map((start) => parseInt(hex.slice(start, start + 2), 16) / 255);
  const linear = channels.map((value) =>
    value <= 0.03928 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4,
  );
  const luminance = 0.2126 * (linear[0] ?? 0) + 0.7152 * (linear[1] ?? 0) + 0.0722 * (linear[2] ?? 0);
  // Ink (#2A0E33) and white meet at about 0.18: above it, ink has the better contrast.
  return luminance > 0.18;
}

/**
 * The cover's background on a card: the colour the site draws the cover in, whatever the rating
 * (Robert, 11 Dec 2026, replacing P07's plain cover for every Young Adult and Adult story). Only
 * an Adult story with sexual content or nudity, or an Erotica genre, draws the plain cover, as
 * link_card_story_details() marks it ('plain'); a card from before that flag keeps the plain cover
 * for any Adult story, so nothing older shows more than it did. A drawn cover shows the writer's
 * colour, an automatic or uploaded one the automatic design's colour (automatic_cover_background()),
 * and an official national anthem its flag's colour (ANTHEM-FLAGS-1).
 * A writer's own cover gives the nearest of the twelve colors (cover-picture.ts, S1-E18-61).
 *
 * @param details - the story's details
 * @returns the background colour, or null for the plain cover
 */
export function coverColourFor(details: Pick<StoryCardDetails, 'rating' | 'cover'>): string | null {
  const isPlain = details.cover.plain ?? details.rating === '18_plus';
  if (isPlain) return null;
  if (details.cover.own) return linkPreviewPalette[details.cover.own.colour];
  // ANTHEM-FLAGS-1 (DESIGN, 16 Dec 2026, 20:37 UTC): an official national anthem takes its flag's
  // colour, the same one the site's cover shows; any other story keeps its own.
  const anthemColour = details.cover.anthem_flag
    ? anthemCoverColourName(details.cover.anthem_flag)
    : null;
  const background = anthemColour ?? details.cover.background ?? '';
  const palette: Record<string, string> = linkPreviewPalette;
  // Ink only when the database sent no colour the palette knows (an older card's details).
  return palette[background] ?? cardColours.ink;
}

/**
 * The title's size on a cover's paper label: 10% of the cover's width, as the site draws it,
 * smaller only when the title would run past the label's room or its longest word past the line,
 * never under 11 px (DoD: every cover shows the full title; S1-E3-21: a word never breaks).
 *
 * @param title - the story's title
 * @param coverWidth - the cover's width in pixels
 * @returns the font size in pixels
 */
export function coverTitleSize(title: string, coverWidth: number): number {
  // The label is 80.8% of the cover wide with 4% padding each side; it may grow down to 12%
  // from the bottom, so about 70% of the cover's height holds words.
  const lineWidth = coverWidth * 0.728;
  const roomHeight = coverWidth * 1.5 * 0.7;
  // Chinese and Japanese wrap after any character, so there each character is a word.
  const words = title.split(/\s+|(?=[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}])/u);
  const longestWord = Math.max(...words.map((word) => word.length));
  let size = coverWidth * 0.1;
  while (size > 11) {
    // Literata 600 averages about 0.56 of its size a character.
    const lines = Math.ceil((title.length * size * 0.56) / lineWidth);
    // A word can hold many wide letters, so it counts a little more than the average.
    const longestWordFits = longestWord * size * 0.62 <= lineWidth;
    if (longestWordFits && lines * size * 1.25 <= roomHeight) return Math.round(size);
    size -= 1;
  }
  return 11;
}

/**
 * The title's size beside the cover: the board's 84 px (canvas Version 46), smaller for longer titles so the whole
 * title fits the 676 px column (it is never cut).
 *
 * @param title - the story's title
 * @returns { fontSize, lineHeight } in pixels
 */
export function cardTitleSize(title: string): { fontSize: number; lineHeight: number } {
  // Canvas Version 46 (Robert, 11 Dec 2026): bigger words, so a card shown small still reads.
  if (title.length <= 24) return { fontSize: 84, lineHeight: 90 };
  if (title.length <= 48) return { fontSize: 72, lineHeight: 78 };
  if (title.length <= 80) return { fontSize: 48, lineHeight: 54 };
  return { fontSize: 40, lineHeight: 46 };
}

/**
 * The letters the card fonts hold: Inter and Literata in their Latin, Cyrillic, Greek and
 * Vietnamese sets, plus digits, punctuation and joining marks. Anything else (Arabic, Hebrew,
 * Chinese, Japanese, Korean, Devanagari, emoji and so on) would draw as empty boxes.
 */
const drawableText = /^[\p{Script=Latin}\p{Script=Cyrillic}\p{Script=Greek}\p{Script=Common}\p{Script=Inherited}]*$/u;
const pictographs = /\p{Extended_Pictographic}/u;

/**
 * True when every word a card would show is in letters its fonts can draw. A card that fails
 * keeps no picture, and the page keeps today's colour square (DoD: a cover never shows a title
 * cut or garbled; board-fixes row for the scripts a later font set adds).
 *
 * @param details - what the card shows
 * @returns true when the card can be drawn
 */
export function canDrawCard(details: CardDetails): boolean {
  return cardTexts(details).every(
    (text) => drawableText.test(text) && !pictographs.test(text) && fontsHold(text),
  );
}

/**
 * Every word a card draws from its details (the card's own words come from the locale files,
 * which the fonts always hold).
 *
 * @param details - what the card shows
 * @returns the texts
 */
function cardTexts(details: CardDetails): string[] {
  if (details.kind === 'writer') return [details.name, details.line ?? ''];
  if (isStoryCard(details)) return [details.title, details.writer, details.blurb ?? '', details.genre ?? ''];
  if (isWebsiteCard(details)) return websiteCardTexts(details);
  return moreCardTexts(details);
}

/**
 * The words a chapter, space, thread or no-name card draws from its details.
 *
 * @param details - what the card shows
 * @returns the texts
 */
function moreCardTexts(
  details: Exclude<CardDetails, StoryCardDetails | WriterCardDetails | WebsiteCardDetails>,
): string[] {
  switch (details.kind) {
    case 'chapter':
      return [details.story_title, details.writer, details.title ?? '', details.genre ?? ''];
    case 'space':
      return [details.name];
    case 'thread':
      return [details.title, details.space_name];
    default:
      return [];
  }
}

/**
 * Whether a card is a story's or a classic's (both share one details shape).
 *
 * @param details - what the card shows
 * @returns true for a story or classic card
 */
export function isStoryCard(details: CardDetails): details is StoryCardDetails {
  return details.kind === 'story' || details.kind === 'classic';
}

/** The website's card kinds (13b part 3). */
const websiteKinds: ReadonlySet<string> = new Set(['site', 'join', 'invite', 'help', 'guide', 'landing']);

/**
 * Whether a card is one of the website's (the site, sign-up, invite, help, guide or landing card).
 *
 * @param details - what the card shows
 * @returns true for a website card
 */
export function isWebsiteCard(details: CardDetails): details is WebsiteCardDetails {
  return websiteKinds.has(details.kind);
}
