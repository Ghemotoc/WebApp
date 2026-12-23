/**
 * LandingBlockView: one block of a landing page, as visitors see it (story S1-E11-14; bundle
 * CONTESTS-13a1).
 *
 * Every block is real HTML text with one heading level: the hero is the page's h1 and every other
 * block an h2 (criterion 4, one heading order). Long text is the CMS's safe Markdown subset
 * (CmsMarkdown: no raw HTML, links get rel="nofollow ugc noopener"). No countdowns and no "only
 * today": copy aimed at minors must not pressure them (story legal notes).
 * Part a2a: a Text block may carry a picture (LandingPicture), and Featured stories draws a
 * shelf of story cards (FeaturedStoriesBlock). Part a2b: Remind me (RemindMeBlock). The page
 * builder's blocks (S1-E11-34) are drawn by BuilderBlocks. LANDING-CTA adds the two blocks a
 * visitor can use before joining: Try the editor (TryEditorBlock) and Read a first chapter now
 * (FirstChapterBlock). The Plans page's cards and table (PLANS-1, board A10b) are PlanCardsBlock
 * and PlanTableBlock. LANDING-FIX-1b adds each page's signature section (SignatureBlockView):
 * three ways, story shelves, a noticeboard, a term timeline and a facts table. ABOUT-3 adds the
 * About us page's nine sections (about/AboutBlockView.tsx, a lazy chunk), S1-E11-92 the product
 * pages' cards, try boxes and last band (tools/ToolBlockView.tsx, a lazy chunk).
 * Who shows it: LandingPageView. What it calls: CmsMarkdown and the shared formatters.
 */
import { lazy, type ReactNode } from 'react';

import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { formatCalendarDate } from '@/lib/local-time';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';
import { safeLandingLink } from '@/schemas/landingPages';

import type { LandingExtras } from '../api/landingPages';
import { wordsOf } from '../lib/blocks';
import { isBuilderKind } from '../lib/builderKinds';
import { isAboutKind, isSignatureKind, isToolKind } from '../lib/heroLook';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

import { BuilderBlockView } from './BuilderBlocks';
import { FeaturedStoriesBlock } from './FeaturedStoriesBlock';
import { FirstChapterBlock } from './FirstChapterBlock';
import { LandingPicture } from './LandingPicture';
import { LandingQuestions } from './LandingQuestions';
import { PlanCardsBlock } from './PlanCardsBlock';
import { PlanTableBlock } from './PlanTableBlock';
import { RemindMeBlock } from './RemindMeBlock';
import { SignatureBlockView } from './SignatureBlocks';
import { TryEditorBlock } from './TryEditorBlock';

/**
 * The About us page's sections (ABOUT-3), loaded only on a page that has one, so their code never
 * weighs on the other pages.
 */
const AboutBlockView = lazy(() => import('./about/AboutBlockView'));

/** The product pages' own blocks (S1-E11-92), loaded only on a page that has one. */
const ToolBlockView = lazy(() => import('./tools/ToolBlockView'));

/** What a block needs: the block and the language the visitor reads. */
interface BlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/** What the block view needs: also the page's pictures and story cards, and whether it is the
 * editor's preview. */
interface LandingBlockViewProps extends BlockProps {
  extras: LandingExtras;
  isPreview?: boolean;
  /** The page's main button, drawn again under the steps (board A10); omitted elsewhere. */
  joinButton?: ReactNode;
}

/**
 * A block's heading and its Markdown text.
 *
 * @returns the section
 */
function TextSection({ block, language, extras, isPreview }: LandingBlockViewProps) {
  const body = wordsOf(block, language, 'body');
  return (
    <section className="flex flex-col gap-3">
      <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>
      <LandingPicture
        block={block}
        language={language}
        pictures={extras.pictures}
        isPreview={isPreview}
      />
      {body !== '' && <CmsMarkdown markdown={body} language={language} />}
    </section>
  );
}

/**
 * The three key dates, in a list of labels and values.
 *
 * @returns the section
 */
function KeyDates({ block, language }: BlockProps) {
  const { t } = useLandingPageTranslation();
  const dates = block.dates ?? { entries_open: '', entries_close: '', results: '' };
  const note = wordsOf(block, language, 'note');
  const rows = [
    { label: t('dates.entriesOpen'), value: dates.entries_open },
    { label: t('dates.entriesClose'), value: dates.entries_close },
    { label: t('dates.results'), value: dates.results },
  ];
  return (
    <section className="flex flex-col gap-3">
      <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>
      {/* Label and value rows with a fine line between them (definition of done, design rules). */}
      <dl className="m-0 flex flex-col">
        {rows.map((row) => (
          <div
            key={row.label}
            className="flex flex-wrap justify-between gap-2 border-b border-hairline py-2"
          >
            <dt className="text-ink-muted">{row.label}</dt>
            <dd className="m-0 font-semibold text-ink">
              {row.value === '' ? '' : formatCalendarDate(row.value, language)}
            </dd>
          </div>
        ))}
      </dl>
      {note !== '' && <p className="m-0 text-ink-muted">{note}</p>}
    </section>
  );
}

/**
 * Who can enter: the age groups and the words.
 *
 * @returns the section
 */
function WhoCanEnter({ block, language }: BlockProps) {
  const { t } = useLandingPageTranslation();
  const groups = block.age_groups ?? [];
  return (
    <section className="flex flex-col gap-3">
      <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>
      {/* Small lists in words (Robert's rule for the new look): the age groups joined by middots,
          still a list for screen readers. */}
      <ul
        className="m-0 flex list-none flex-wrap gap-x-2 p-0 type-label font-semibold text-ink-heading"
        aria-label={t('ageGroupsLabel')}
      >
        {groups.map((group, position) => (
          <li key={group}>
            {position > 0 && (
              <span aria-hidden="true" className="mr-2 text-ink-muted">
                ·
              </span>
            )}
            {t(`ageGroups.${group}`)}
          </li>
        ))}
      </ul>
      <CmsMarkdown markdown={wordsOf(block, language, 'body')} language={language} />
    </section>
  );
}

/**
 * The rules: a short summary and the link to the full rules.
 *
 * @returns the section
 */
function Rules({ block, language }: BlockProps) {
  const body = wordsOf(block, language, 'body');
  const linkTo = useWebsiteLink();
  return (
    <section className="flex flex-col gap-3">
      <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>
      {body !== '' && <CmsMarkdown markdown={body} language={language} />}
      <a
        href={linkTo(safeLandingLink(block.link))}
        className="inline-flex min-h-11 w-fit items-center font-semibold text-link underline"
      >
        {wordsOf(block, language, 'link_label')}
      </a>
    </section>
  );
}

/**
 * Draws the blocks that need data or behaviour beyond their own words: featured stories, the
 * reminder sign-up, the small editor and a random first chapter (LANDING-CTA). Anything else is a heading and Markdown text (text, prize and how to enter, and a text
 * block's picture too).
 *
 * @returns the block
 */
function ExtrasOrTextBlock(props: LandingBlockViewProps) {
  const { block, language, extras } = props;
  if (block.kind === 'featured') {
    const stories = extras.featured === null ? null : (extras.featured[block.id] ?? []);
    return <FeaturedStoriesBlock block={block} language={language} stories={stories} />;
  }
  if (block.kind === 'remind_me') {
    return <RemindMeBlock block={block} language={language} reminder={extras.reminder} />;
  }
  if (block.kind === 'try_editor') return <TryEditorBlock block={block} language={language} />;
  if (block.kind === 'first_chapter')
    return <FirstChapterBlock block={block} language={language} />;
  return <TextSection {...props} />;
}

/**
 * Draws a block that belongs to one of the block families kept in their own files: the page
 * builder's blocks, each landing page's signature section, the About us page's sections and the
 * product pages' blocks.
 *
 * @returns the block, or null when its kind belongs to none of them
 */
function familyBlockView(props: LandingBlockViewProps): ReactNode {
  const { block, language } = props;
  // The page builder's blocks (S1-E11-34) live in BuilderBlocks.tsx.
  if (isBuilderKind(block.kind)) return <BuilderBlockView {...props} />;
  // Each landing page's signature section (LANDING-FIX-1b) lives in SignatureBlocks.tsx.
  if (isSignatureKind(block.kind)) {
    return <SignatureBlockView block={block} language={language} isPreview={props.isPreview} />;
  }
  // The About us page's own sections (ABOUT-3) live in about/. While they load, the whole page
  // waits in LandingPageView's one waiting place, so no block shows first and then jumps (SPEED-2).
  if (isAboutKind(block.kind)) return <AboutBlockView block={block} language={language} />;
  // The product pages' cards, try boxes and last band (S1-E11-92) live in tools/.
  if (isToolKind(block.kind)) {
    return <ToolBlockView block={block} language={language} joinButton={props.joinButton} />;
  }
  return null;
}

/**
 * Renders one block by its kind. The hero is drawn by LandingPageView, around the page title.
 *
 * @returns the block, or nothing for the hero
 */
export function LandingBlockView(props: LandingBlockViewProps) {
  const { block, language } = props;
  if (block.kind === 'key_dates') return <KeyDates block={block} language={language} />;
  if (block.kind === 'who_can_enter') return <WhoCanEnter block={block} language={language} />;
  if (block.kind === 'rules') return <Rules block={block} language={language} />;
  if (block.kind === 'questions') return <LandingQuestions block={block} language={language} />;
  if (block.kind === 'hero') return null;
  // The Plans page's blocks (PLANS-1, board A10b).
  if (block.kind === 'plan_cards') return <PlanCardsBlock block={block} language={language} />;
  if (block.kind === 'plan_table') return <PlanTableBlock block={block} language={language} />;
  const familyView = familyBlockView(props);
  if (familyView !== null) return familyView;
  return <ExtrasOrTextBlock {...props} />;
}
