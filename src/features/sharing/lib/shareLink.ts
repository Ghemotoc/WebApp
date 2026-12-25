/**
 * The link a reader shares for a chapter (story S1-E4-05, second criterion: "it carries no
 * identifier of the person who shared it"; legal note: no tracking parameters).
 *
 * The link is the chapter's own public address on the website: no sharer ID, no "utm_" or other
 * tracking parameter. The one thing added is the language the preview is worded in ("?lang=sv",
 * src/lib/linkLanguage.ts; S1-E18-35), one of ten and none for English, so it names nobody. The website's domain comes from the
 * brand config (CLAUDE.md: names and domains are settings, not code). A visitor who opens it sees
 * the teaser (S1-E4-04), and chat apps get the link preview from functions/s/[[path]].ts.
 * Who calls it: ShareButton, ShareDialog, the quote card, the share bar's passage link, the
 * picture card (S1-E4-11) and, for a whole story, StoryShareButton (IDEAS-1c).
 */
import { brand } from '@/config/brand';
import { spotFor, type SpotRange } from '@/lib/chapter-blocks';
import { linkInLanguage } from '@/lib/linkLanguage';

import type { ChapterAddress } from '../api/sharing';

/**
 * A chapter's plain address, before the preview's language is added.
 *
 * @param address - the chapter
 * @param siteUrl - the website's address
 * @returns the address, for example "https://example.com/s/my-story/abcd1234"
 */
function chapterLink(address: ChapterAddress, siteUrl: string): string {
  const base = siteUrl.replace(/\/+$/, '');
  return `${base}/s/${encodeURIComponent(address.storySlug)}/${encodeURIComponent(address.chapterCode)}`;
}

/**
 * Builds a chapter's share link.
 *
 * @param address - the chapter
 * @param siteUrl - the website's address, "https://…" (the brand's, unless a test passes one)
 * @returns the full link, for example "https://example.com/s/my-story/abcd1234?lang=sv"
 */
export function chapterShareLink(address: ChapterAddress, siteUrl: string = brand.siteUrl): string {
  return linkInLanguage(chapterLink(address, siteUrl));
}

/**
 * Builds a whole story's share link (IDEAS-1c, idea IDEA-20261031-11): the story page's own
 * address, in the sharer's language like a chapter's.
 *
 * @param storySlug - the story's address
 * @param siteUrl - the website's address (the brand's, unless a test passes one)
 * @returns the full link, for example "https://example.com/s/my-story"
 */
export function storyShareLink(storySlug: string, siteUrl: string = brand.siteUrl): string {
  const base = siteUrl.replace(/\/+$/, '');
  return linkInLanguage(`${base}/s/${encodeURIComponent(storySlug)}`);
}

/**
 * Builds the link to a spot in a chapter: a passage or a picture (story S1-E4-11). Still nothing
 * about the person who shared it: only which blocks.
 *
 * @param address - the chapter
 * @param range - the blocks the passage or picture covers
 * @param siteUrl - the website's address (the brand's, unless a test passes one)
 * @returns the full link, for example "https://example.com/s/my-story/abcd1234/p3-5"
 */
export function passageShareLink(
  address: ChapterAddress,
  range: SpotRange,
  siteUrl: string = brand.siteUrl,
): string {
  return linkInLanguage(`${chapterLink(address, siteUrl)}/${spotFor(range)}`);
}

/**
 * A share link without the preview's language, for a place that shows no preview: a forum post, a
 * printed card.
 *
 * @param link - a full link
 * @returns the plain address
 */
export function plainLink(link: string): string {
  return link.split('?')[0] ?? link;
}

/**
 * The link as the card prints it: no "https://" and no language, so it reads like an address.
 *
 * @param link - a full link
 * @returns the link without its scheme
 */
export function printedLink(link: string): string {
  return plainLink(link).replace(/^https?:\/\//, '');
}
