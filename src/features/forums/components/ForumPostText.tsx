/**
 * ForumPostText: a forum post's words as HTML (bundle FORUMS-1, part b; S1-E8-02; board 5.2).
 *
 * Safety (CLAUDE.md rule 8, criteria 1 and 2): the server checked the text on save
 * (check_forum_post_text()), and it is cleaned again here: SafeMarkdown (src/components/ui/) never renders raw HTML
 * (skipHtml), so no script, iframe or style can run; only paragraphs, line breaks, bold, italic,
 * links, quotes and lists are drawn ("Simple formatting only", board 5.2), anything else is
 * unwrapped to its words; links keep only http, https and mailto addresses, get
 * rel="nofollow ugc noopener" and open in a new tab.
 * Who uses it: ForumPostCard; PostHistory for the earlier versions; ForumQuoteBlock for quotes.
 */
import type { Components } from 'react-markdown';

import { SafeMarkdown } from '@/components/ui/SafeMarkdown';
import { safeMarkdownElements } from '@/components/ui/safeMarkdownElements';

/** How each element looks; links are SafeMarkdown's own (SafeLink: safe only, never followed). */
const components: Components = {
  p: ({ children, dir }) => (
    <p dir={dir} className="m-0 mt-3 first:mt-0">
      {children}
    </p>
  ),
  blockquote: ({ children }) => (
    <blockquote className="m-0 mt-3 rounded-card bg-panel px-4 py-3 text-ink-muted first:mt-0">
      {children}
    </blockquote>
  ),
  ul: ({ children, dir }) => (
    <ul dir={dir} className="m-0 mt-3 list-disc ps-6 first:mt-0">
      {children}
    </ul>
  ),
  ol: ({ children, dir }) => (
    <ol dir={dir} className="m-0 mt-3 list-decimal ps-6 first:mt-0">
      {children}
    </ol>
  ),
};

/**
 * Renders the words.
 *
 * @param props.text - the post as stored
 * @returns the words as HTML, in type-long, 17/28 (design books item 11: posts are read for more than a few lines)
 */
export function ForumPostText({ text }: { text: string }) {
  return (
    <div className="member-words type-long break-words text-ink">
      <SafeMarkdown text={text} elements={safeMarkdownElements.forumPost} components={components} />
    </div>
  );
}
