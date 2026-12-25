/**
 * plainSnippet: a search result's words without the signs that shape them (story S1-E17-36).
 *
 * The database cuts a snippet out of the text as the writer typed it, so a result showed
 * "## The town", "**never**" and "[[Mara]]". A result is a few plain words, so the signs go.
 * Who calls it: components/SearchResultItem.tsx. What it calls: withoutLinkBrackets().
 */
import { withoutLinkBrackets } from './crossLinks';

/**
 * Takes the Markdown signs and link brackets out of a snippet.
 *
 * @param snippet - the text around the match, as stored
 * @returns the words
 */
export function plainSnippet(snippet: string): string {
  return (
    withoutLinkBrackets(snippet)
      // A web link reads as its words: "[the map](https://…)" is "the map".
      .replace(/\[([^\]\n]+)\]\([^)\s]*\)/g, '$1')
      // Bold signs.
      .replaceAll('**', '')
      // A heading's, a quote's or a bullet's sign at the start of a line.
      .replace(/(^|\n)\s*(#{1,6}|>|[-*])\s+/g, '$1')
      // A single star that touches a word on its inner side: italic.
      .replace(/\*(\S(?:[^*\n]*\S)?)\*/g, '$1')
  );
}
