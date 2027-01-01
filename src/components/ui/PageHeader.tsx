/**
 * PageHeader: the one way a member page starts (story S1-E20-01, design review of 31 Dec 2026,
 * system 1, board R1-PageHeaders; approved by Robert, 31 Dec 2026).
 *
 * Two of the three kinds of page start live here:
 * - Plain, for lists and tools (Read, a genre, Together, guides): on the white page, the path when
 *   the page has one, the title, one line under it and at most one main action, which stands at the
 *   right of the title from 768 px and under the line on a phone.
 * - Band, for one thing or one service (Classics, Help): the same parts on the lilac band across
 *   the page, with one place at the right for a card.
 * The third kind, Hero, is only for the home page and the landing pages and keeps its own parts
 * (HeroText and LandingHero).
 *
 * The rules this part keeps, so a page can't drift from them:
 * - no small label above the title and no count in it: a number goes in the line or the facts line;
 * - one h1, at 34 px on phones and 48 px from 1024 px (the page-title utility);
 * - the main action comes right after the title and its line for a keyboard, before any search
 *   field, whatever the width (WCAG 2.2, 2.4.3).
 * Who uses it: the member pages. `src/test/designRules.test.ts` fails when a page outside its
 * shrinking list writes an h1 of its own. What it calls: PageContainer, for the band's column.
 */
import type { ReactNode, Ref } from 'react';

import { cn } from '@/lib/utils';

import { PageContainer } from './PageContainer';

/** What both kinds take. */
interface HeaderParts {
  /** The page's title, its only h1. */
  title: ReactNode;
  /** An id for the h1, when something on the page is named by it. */
  titleId?: string;
  /** A hold on the h1, for a page that moves the focus to it. The h1 then takes focus by script. */
  titleRef?: Ref<HTMLHeadingElement>;
  /** The way back above the title (a Breadcrumb), for lists and guides. Never a small label. */
  path?: ReactNode;
  /** The one line under the title. Search engines read it, so every page keeps it. */
  line?: ReactNode;
  /** Short facts in small type under the line ("312 threads · 4.1k posts"). */
  facts?: ReactNode;
  /** What belongs to the start of the page under the line: a link or a search field. */
  children?: ReactNode;
  /** The language of the title and line, when it isn't the page's (from languageAttributes). */
  languageProps?: { lang?: string; dir?: 'ltr' | 'rtl' };
}

/** A plain header: the parts, and the page's main action. */
interface PlainHeaderProps extends HeaderParts {
  kind?: 'plain';
  /** The one raspberry button, with a quiet one under it at most. */
  action?: ReactNode;
}

/** A band: the parts, and the one card at the right. */
interface BandHeaderProps extends HeaderParts {
  kind: 'band';
  /** The card at the right from 1200 px, under the words below that. */
  card?: ReactNode;
}

/** What the header takes. */
export type PageHeaderProps = PlainHeaderProps | BandHeaderProps;

/**
 * The path, the title, the line and the facts: the same words in both kinds.
 *
 * @param props - the header's parts
 * @returns the words, 12 px apart
 */
function HeaderWords({ title, titleId, titleRef, path, line, facts, languageProps }: HeaderParts) {
  return (
    <div {...languageProps} className="flex min-w-0 flex-col items-start gap-3">
      {path}
      <h1
        id={titleId}
        ref={titleRef}
        tabIndex={titleRef === undefined ? undefined : -1}
        className="page-title max-w-full"
      >
        {title}
      </h1>
      {line !== undefined && <p className="m-0 type-lead">{line}</p>}
      {facts !== undefined && <p className="m-0 type-meta">{facts}</p>}
    </div>
  );
}

/**
 * The plain header. The action stands in a second column from 768 px; in the page's order it comes
 * after the words and before the rest, which is also how a phone draws it.
 *
 * @param props - the parts and the action
 * @returns the header
 */
function PlainHeader({ action, children, ...words }: PlainHeaderProps) {
  const hasAction = action !== undefined;
  return (
    <header
      className={cn(
        'grid grid-cols-1 gap-4',
        hasAction && 'md:grid-cols-[minmax(0,1fr)_auto] md:gap-x-12',
      )}
    >
      <HeaderWords {...words} />
      {hasAction && (
        <div className="flex flex-wrap items-center gap-3 md:flex-col md:items-stretch md:self-start">
          {action}
        </div>
      )}
      {/* empty:hidden: a page may pass parts that draw nothing, and then there is no gap for them. */}
      {children !== undefined && (
        <div className="flex min-w-0 flex-col gap-3 empty:hidden md:col-start-1">{children}</div>
      )}
    </header>
  );
}

/**
 * The lilac band, edge to edge, with its words on the left and its card on the right.
 *
 * @param props - the parts and the card
 * @returns the header
 */
function BandHeader({ card, children, ...words }: BandHeaderProps) {
  return (
    <header className="border-b border-hero-line bg-hero">
      <PageContainer
        className={cn(
          'grid grid-cols-1 items-center gap-10 py-10 lg:py-14',
          card !== undefined && 'min-[1200px]:grid-cols-[minmax(0,1fr)_440px] min-[1200px]:gap-16',
        )}
      >
        <div className="flex min-w-0 flex-col gap-4">
          <HeaderWords {...words} />
          {children}
        </div>
        {card}
      </PageContainer>
    </header>
  );
}

/**
 * Renders the page's header.
 *
 * @param props - the kind and its parts
 * @returns the header with the page's one h1
 */
export function PageHeader(props: PageHeaderProps) {
  if (props.kind === 'band') return <BandHeader {...props} />;
  return <PlainHeader {...props} />;
}
