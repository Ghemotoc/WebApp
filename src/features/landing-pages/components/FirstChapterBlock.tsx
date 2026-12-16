/**
 * FirstChapterBlock: "Read a first chapter now" on a landing page (bundle LANDING-CTA; board
 * A10e): the kicker, the heading and a line of words on the left, and on the right the opening of
 * a first chapter on paper, picked at random among the classics every reader may open, with the
 * link to read the whole chapter and "Another one" for a different story.
 *
 * The passage comes from landing_passage() (the same random, all-ages first chapter the home
 * page's passage panel shows; NEWLOOK-3b), in the page's language, so no account is needed and
 * nothing rated above all ages can appear. While it loads the card says so; when no chapter fits,
 * or the read fails, it says that plainly instead of an empty box. The block's own words come
 * from the CMS (CLAUDE.md rule 4); "Another one" and the states are interface text.
 * LANDING-FIX-1b: the paper itself is FirstChapterPaper, which the Read page's hero draws too.
 * Who shows it: LandingBlockView. What it calls: FirstChapterPaper and wordsOf.
 */
import { SplitHeadingWords } from '@/components/ui/SplitHeadingWords';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';

import { FirstChapterPaper } from './FirstChapterPaper';

/** What the block needs. */
interface FirstChapterBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/**
 * Renders the block.
 *
 * @returns the section
 */
export function FirstChapterBlock({ block, language }: FirstChapterBlockProps) {
  const kicker = wordsOf(block, language, 'kicker');
  const body = wordsOf(block, language, 'body');
  return (
    <section className="grid items-start gap-8 rounded-card bg-card-sky p-6 text-on-card lg:grid-cols-[5fr_7fr] lg:p-12">
      {/* Step 1: what the block offers, in the CMS's words. */}
      <div className="flex min-w-0 flex-col gap-3">
        {kicker !== '' && <p className="eyebrow-type m-0 text-on-card">{kicker}</p>}
        {/* A heading beside the chapter: at most three words a line (SPLIT-HEADINGS). */}
        <h2 className="m-0 type-h2 text-on-card wrap-anywhere">
          <SplitHeadingWords heading={wordsOf(block, language, 'heading')} />
        </h2>
        {body !== '' && <p className="m-0 type-long text-on-card">{body}</p>}
      </div>
      {/* Step 2: a random first chapter, readable without an account. */}
      <FirstChapterPaper
        language={language}
        buttonLabel={wordsOf(block, language, 'button_label')}
        titleTag="h3"
      />
    </section>
  );
}
