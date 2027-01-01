/**
 * CmsMarkdown: shows a help page or an answer written in the CMS (story S1-E11-12).
 *
 * Who uses it: HelpPageView and QuestionList.
 * What it does: renders the safe Markdown subset with react-markdown, which never renders raw
 * HTML (CLAUDE.md rule 8). Links to our own pages stay in the app; any other link opens with
 * rel="nofollow ugc noopener" and only when it is an http, https or mailto address
 * (src/lib/safe-links.ts). Headings start at h2, because the page has its own h1 (S1-E11-12:
 * one h1 and real headings). The product name placeholder is filled from the brand config. Each
 * h2 carries an id from its words (lib/cmsHeadings.ts), so the "In this page" box beside a help
 * page can link to it (NEWLOOK-12b, board J26). A quoted scene or poem is set in, in the story
 * font (S1-E11-66). A guide's visual blocks give their own text style (textClass) and the phrases to
 * mark (S1-E11-126).
 */
import type { ComponentPropsWithoutRef, ReactNode } from 'react';
import Markdown, { type Components, type ExtraProps } from 'react-markdown';

import { brand } from '@/config/brand';
import { fillBrandTokens } from '@/features/legal/lib/fillBrandTokens';
import { isAllowedLink } from '@/lib/safe-links';

import { headingAnchor, textOfChildren } from '../lib/cmsHeadings';
import { markPhrases, type NumberedPhrase } from '../lib/markPhrases';

import { WebsiteLink } from './WebsiteLink';
import { languageAttributes } from '@/lib/text-direction';

/** What the component needs. */
interface CmsMarkdownProps {
  markdown: string;
  /** The language of this text, which can differ from the interface (WCAG 2.2, 3.1.2). */
  language: string;
  /**
   * True for a writing guide's article text (NEWLOOK-4d, board A13 .art-txt): Inter 18/30 in the
   * body colour with 20 px between paragraphs, instead of the default type-long in muted text.
   */
  isArticle?: boolean;
  /** A text style of its own, in place of both: size, color and the gap between paragraphs. */
  textClass?: string;
  /** Phrases to mark, each with the number of its note; `drawMark` draws them. */
  phrases?: readonly NumberedPhrase[];
  drawMark?: (words: string, number: number, signsAfter: string) => ReactNode;
}

/**
 * One link: ours in the app, anyone else's only when it is safe.
 *
 * @returns the link, or its words alone when the address isn't allowed
 */
function CmsLink({ href, children }: ComponentPropsWithoutRef<'a'>) {
  const address = href ?? '';
  const linkClass = 'text-link underline hover:text-link-hover';
  if (address.startsWith('/')) {
    return (
      <WebsiteLink to={address} className={linkClass}>
        {children}
      </WebsiteLink>
    );
  }
  if (!isAllowedLink(address)) return <>{children}</>;
  return (
    <a href={address} rel="nofollow ugc noopener" className={linkClass}>
      {children}
    </a>
  );
}

/**
 * A section heading: an h2 with an id from its words, the target of an "In this page" link.
 *
 * @returns the heading
 */
function SectionHeading({ children }: { children?: ReactNode }) {
  return (
    <h2
      id={headingAnchor(textOfChildren(children))}
      className="m-0 scroll-mt-24 font-heading type-heading text-ink-heading"
    >
      {children}
    </h2>
  );
}

/** What a quoted passage needs: its paragraphs and the gap between them. */
interface QuotedPassageProps {
  children?: ReactNode;
  /** The same gap class as the text around it, so a quoted scene keeps the page's rhythm. */
  gapClass: string;
}

/**
 * A quoted scene, letter or poem in a guide or on a Help page (S1-E11-66): set in by 24 px, in the
 * story font and the story text colour. No line, edge or box (Robert, 19 Dec 2026). The lines of a
 * poem come from Markdown's own line breaks, and its stanzas are paragraphs.
 *
 * @returns the passage as a real blockquote, which screen readers announce
 */
function QuotedPassage({ children, gapClass }: QuotedPassageProps) {
  return (
    <blockquote className={`m-0 flex flex-col ps-6 font-story text-story-ink ${gapClass}`}>
      {children}
    </blockquote>
  );
}

/** How each Markdown element looks; h1 becomes h2 so the page keeps one h1. */
const cmsComponents: Components = {
  h1: ({ children }) => <SectionHeading>{children}</SectionHeading>,
  h2: ({ children }) => <SectionHeading>{children}</SectionHeading>,
  h3: ({ children }) => (
    <h3 className="m-0 font-heading type-long font-bold text-ink-heading">{children}</h3>
  ),
  p: ({ children }) => <p className="m-0">{children}</p>,
  ul: ({ children }) => <ul className="m-0 flex list-disc flex-col gap-2 ps-4">{children}</ul>,
  ol: ({ children }) => <ol className="m-0 flex list-decimal flex-col gap-2 ps-4">{children}</ol>,
  li: ({ children }) => <li>{children}</li>,
  a: ({ href, children }) => <CmsLink href={href}>{children}</CmsLink>,
  img: () => null,
  blockquote: ({ children }) => <QuotedPassage gapClass="gap-3">{children}</QuotedPassage>,
};

/**
 * Says whether every item of a list opens with bold words, as a guide's list of terms does.
 *
 * @param list - the list as Markdown read it
 * @returns true when each item's first words are bold
 */
function startsEachItemInBold(list: ExtraProps['node']): boolean {
  // Step 1: the items alone; the line breaks between them are text.
  const items = (list?.children ?? []).filter((child) => child.type === 'element');
  // Step 2: each item's first piece is a bold one.
  return items.every((item) => {
    const first = item.children[0];
    return first?.type === 'element' && first.tagName === 'strong';
  });
}

/**
 * The gap between a guide's list items: 12 px when each opens in bold, so the terms stand apart,
 * otherwise the usual 8 px (S1-E11-123).
 *
 * @param list - the list as Markdown read it
 * @returns the gap class
 */
function articleListGap(list: ExtraProps['node']): string {
  return startsEachItemInBold(list) ? 'gap-3' : 'gap-2';
}

/**
 * The same in a guide's article text, whose paragraphs stand 20 px apart. Its lists stop at 66
 * characters a line, as its paragraphs do.
 */
const articleComponents: Components = {
  ...cmsComponents,
  ul: ({ children, node }) => (
    <ul className={`m-0 flex max-w-[66ch] list-disc flex-col ps-5 ${articleListGap(node)}`}>
      {children}
    </ul>
  ),
  ol: ({ children, node }) => (
    <ol className={`m-0 flex max-w-[66ch] list-decimal flex-col ps-5 ${articleListGap(node)}`}>
      {children}
    </ol>
  ),
  blockquote: ({ children }) => <QuotedPassage gapClass="gap-5">{children}</QuotedPassage>,
};

/**
 * Renders the Markdown, in type-long (17/28): CMS text (Help, answers, legal notes, landing
 * pages) is read for more than a few lines (design books item 11, Robert, approved 23 Nov 2026).
 * A guide's article text (isArticle) takes the board's 18/30 in the body colour instead.
 *
 * @returns the text as real HTML
 */
export function CmsMarkdown({ markdown, language, isArticle = false, ...extra }: CmsMarkdownProps) {
  // Step 1: the text style.
  const usualClass = isArticle ? 'gap-5 type-lead text-ink' : 'gap-3 type-long text-ink-muted';
  // Step 2: the marks, only for a text that has some.
  const { phrases = [], drawMark } = extra;
  const components: Components = {
    ...(isArticle ? articleComponents : cmsComponents),
    ...(drawMark && {
      mark: ({ children, id, title = '' }) => (
        <>{drawMark(textOfChildren(children), Number(id), title)}</>
      ),
    }),
  };
  return (
    <div
      {...languageAttributes(language)}
      className={`flex flex-col ${extra.textClass ?? usualClass}`}
    >
      <Markdown
        components={components}
        rehypePlugins={phrases.length > 0 ? [markPhrases(phrases)] : []}
        skipHtml
      >
        {fillBrandTokens(markdown, brand)}
      </Markdown>
    </div>
  );
}
