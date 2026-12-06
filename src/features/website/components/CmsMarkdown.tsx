/**
 * CmsMarkdown: shows a help page or an answer written in the CMS (story S1-E11-12).
 *
 * Who uses it: HelpPageView and QuestionList.
 * What it does: renders the safe Markdown subset with react-markdown, which never renders raw
 * HTML (CLAUDE.md rule 8). Links to our own pages stay in the app; any other link opens with
 * rel="nofollow ugc noopener" and only when it is an http, https or mailto address
 * (src/lib/safe-links.ts). Headings start at h2, because the page has its own h1 (S1-E11-12:
 * one h1 and real headings). The product name placeholder is filled from the brand config.
 */
import type { ComponentPropsWithoutRef } from 'react';
import Markdown, { type Components } from 'react-markdown';

import { brand } from '@/config/brand';
import { fillBrandTokens } from '@/features/legal/lib/fillBrandTokens';
import { isAllowedLink } from '@/lib/safe-links';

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

/** How each Markdown element looks; h1 becomes h2 so the page keeps one h1. */
const cmsComponents: Components = {
  h1: ({ children }) => (
    <h2 className="m-0 font-heading type-heading font-bold text-ink-heading">{children}</h2>
  ),
  h2: ({ children }) => (
    <h2 className="m-0 font-heading type-heading font-bold text-ink-heading">{children}</h2>
  ),
  h3: ({ children }) => (
    <h3 className="m-0 font-heading type-long font-bold text-ink-heading">{children}</h3>
  ),
  p: ({ children }) => <p className="m-0">{children}</p>,
  ul: ({ children }) => <ul className="m-0 flex list-disc flex-col gap-2 pl-4">{children}</ul>,
  ol: ({ children }) => <ol className="m-0 flex list-decimal flex-col gap-2 pl-4">{children}</ol>,
  li: ({ children }) => <li>{children}</li>,
  a: ({ href, children }) => <CmsLink href={href}>{children}</CmsLink>,
  img: () => null,
};

/**
 * Renders the Markdown, in type-long (17/28): CMS text (Help, answers, legal notes, landing
 * pages) is read for more than a few lines (design books item 11, Robert, approved 23 Nov 2026).
 * A guide's article text (isArticle) takes the board's 18/30 in the body colour instead.
 *
 * @returns the text as real HTML
 */
export function CmsMarkdown({ markdown, language, isArticle = false }: CmsMarkdownProps) {
  const textClass = isArticle ? 'gap-5 type-lead text-ink' : 'gap-3 type-long text-ink-muted';
  return (
    <div {...languageAttributes(language)} className={`flex flex-col ${textClass}`}>
      <Markdown components={cmsComponents} skipHtml>
        {fillBrandTokens(markdown, brand)}
      </Markdown>
    </div>
  );
}
