/**
 * One story as a Markdown file (.md), for "Download" on the Chapters page (bundle NEWLOOK-7a,
 * board D19: Word, PDF or Markdown, made on this device).
 *
 * The file, top to bottom: the title as the one "#" heading, the by-line, then each chapter as a
 * "##" heading ("Chapter 3: Oranges") followed by its text as the writer stored it (ADR 0005's
 * Markdown subset, which any Markdown editor reads), with three changes so the file stands on its
 * own:
 *   - each note becomes a numbered Markdown footnote ("[^1]"), the notes listed under the chapter
 *     and numbered on through the whole story (footnotesAsMarkdown(), BOOKS-D05b);
 *   - a picture becomes the line the Word file leaves for one it can't show ("Picture: <alt>"),
 *     because the picture itself lives in our storage, not in the file;
 *   - a music or video card becomes a plain link to its source.
 * Who calls it: storyDownload.ts. What it calls: the footnote, picture and embed readers in
 * src/lib. It is pure, so it is tested alone.
 */
import { footnotesAsMarkdown } from '@/lib/chapter-footnotes';
import { EMBED_ADDRESS_PREFIX } from '@/lib/chapter-embeds';
import { PICTURE_ADDRESS_PREFIX } from '@/lib/chapter-pictures';
import type { WordChapter, WordEmbed, WordLabels, WordStory } from '@/lib/word/wordTypes';

/** A picture or card as stored: "![words](picture:…)" or "![words](embed:…)". */
const MEDIA_PATTERN = /!\[([^\]]*)\]\(((?:picture|embed):[^)\s]*)\)/g;

/**
 * A picture's or card's stored line, as the Markdown file shows it.
 *
 * @param words - the alt text or the card's title as written in the text
 * @param address - "picture:<id>" or "embed:<id>"
 * @returns the replacement text
 */
function mediaLine(
  words: string,
  address: string,
  embeds: Map<string, WordEmbed>,
  labels: WordLabels,
): string {
  // Step 1: a picture leaves its words, as the Word file does for one it can't show.
  if (address.startsWith(PICTURE_ADDRESS_PREFIX)) return `*${labels.pictureMissing(words)}*`;
  // Step 2: a card becomes a link to its source, or the "details are gone" words.
  const embed = embeds.get(address.slice(EMBED_ADDRESS_PREFIX.length));
  if (embed === undefined) return `*${labels.embedMissing}*`;
  return `${labels.embedLine(embed.title)}: <${embed.url}>`;
}

/**
 * A chapter's heading: "Chapter 3: Oranges", or "Chapter 3" when it has no title.
 *
 * @returns the "##" heading line
 */
function chapterHeading(chapter: WordChapter, labels: WordLabels): string {
  const number = labels.chapterNumber(chapter.position);
  const title = chapter.title?.trim() ?? '';
  return title === '' ? `## ${number}` : `## ${number}: ${title}`;
}

/**
 * Builds the file's text.
 *
 * @param story - the story in the shared builders' shape (storiesForWord.ts)
 * @param embeds - the music and video cards by ID
 * @param labels - the translated words the Word file uses too
 * @returns the Markdown text, ending in one line break
 */
export function storyToMarkdown(
  story: WordStory,
  embeds: Map<string, WordEmbed>,
  labels: WordLabels,
): string {
  // Step 1: the title and the by-line.
  const parts = [`# ${story.title}`, labels.byLine(story.writerName)];
  let nextNoteNumber = 1;
  // Step 2: each chapter, its notes numbered on from the chapter before.
  for (const chapter of story.chapters) {
    const withMedia = chapter.markdown.replace(MEDIA_PATTERN, (_whole, words: string, address) =>
      mediaLine(words, String(address), embeds, labels),
    );
    const { text, notes } = footnotesAsMarkdown(withMedia, nextNoteNumber);
    parts.push(chapterHeading(chapter, labels), text.trim());
    if (notes.length > 0) {
      parts.push(notes.map((note, order) => `[^${nextNoteNumber + order}]: ${note}`).join('\n'));
    }
    nextNoteNumber += notes.length;
  }
  return `${parts.filter((part) => part !== '').join('\n\n')}\n`;
}
