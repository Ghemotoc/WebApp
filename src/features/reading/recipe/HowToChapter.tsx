/**
 * HowToChapter: a How-to chapter in the reader (COOK-3b, board K02), drawn from its fields in
 * place of the Markdown text: the photo of the finished piece (S1-E3-14), the facts row (Difficulty, Time, Makes), Materials and Tools as two
 * ticked lists side by side, the Safety notes box before the steps, the steps with ticks and
 * check lines, then The story behind it.
 *
 * A lazy chunk, like the recipe view, with the same "recipes" texts. When the fields can't be
 * read, or hold neither materials nor steps, the chapter's Markdown text shows instead
 * (`fallback`): COOK-3a writes it from the same fields on every save. Ticks stay on this device
 * ("Ticks stay on this device.", with Clear ticks). Right-click, copy, cut and dragging are off
 * as on any writer's text (useCopyProtection).
 * Who uses it: ReadingPaper's ChapterTextBlock, through React.lazy. What it calls: the parts in
 * this folder and readHowToFields().
 */
import { useRef, type ReactNode } from 'react';

import { Button } from '@/components/ui/Button';

import { useCopyProtection } from '../hooks/useCopyProtection';
import { useRecipeTranslation } from '../registerRecipeTranslations';

import { HowToFactsRow } from './HowToFactsRow';
import { HowToLists } from './HowToLists';
import { readHowToFields } from './howToReading';
import { HowToSafetyNotes } from './HowToSafetyNotes';
import { HowToSteps } from './HowToSteps';
import { LayoutPictureView, type ChapterPictures } from './LayoutPictureView';
import { useRecipeTicks } from './useRecipeTicks';

/** What the how-to view needs. */
export interface HowToChapterProps {
  chapterId: string;
  /** get_chapter()'s layout_fields, unread. */
  layoutFields: unknown;
  /** The chapter's pictures with their check state and address, by ID. */
  pictures: ChapterPictures;
  /** The writer's pen name or @username, under The story behind it. */
  writerName: string;
  /** What shows when the fields can't be used: the chapter's own text. */
  fallback: ReactNode;
}

/** The three lists' ticks, each kept on this device under its own name. */
function useHowToTicks(chapterId: string) {
  const materials = useRecipeTicks(chapterId, 'materials');
  const tools = useRecipeTicks(chapterId, 'tools');
  const steps = useRecipeTicks(chapterId, 'steps');
  return {
    materials,
    tools,
    steps,
    hasTicks: materials.hasTicks || tools.hasTicks || steps.hasTicks,
    clear: () => [materials, tools, steps].forEach((ticks) => ticks.clear()),
  };
}

/**
 * Renders the guide, or the fallback.
 *
 * @returns the guide's sections inside a protected box
 */
export default function HowToChapter(props: HowToChapterProps) {
  const { t } = useRecipeTranslation();
  const boxRef = useRef<HTMLDivElement>(null);
  const ticks = useHowToTicks(props.chapterId);
  useCopyProtection(boxRef, false);
  const fields = readHowToFields(props.layoutFields);
  if (fields === null) return <>{props.fallback}</>;
  return (
    // wrap-anywhere (inherited by every box inside, the cook view included): one very long word
    // a writer typed breaks instead of pushing a phone's page sideways (COOK-QA).
    <div
      ref={boxRef}
      data-protected-text=""
      // The lines stay as the writer typed them (S1-E20-20a, the rule is in index.css).
      data-own-lines=""
      role="group"
      aria-label={t('howTo.label')}
      className="wrap-anywhere"
    >
      <LayoutPictureView picture={fields.picture} pictures={props.pictures} place="text" />
      <HowToFactsRow fields={fields} />
      <HowToLists fields={fields} materialTicks={ticks.materials} toolTicks={ticks.tools} />
      <HowToSafetyNotes notes={fields.safety_notes} />
      <HowToSteps steps={fields.steps} pictures={props.pictures} ticks={ticks.steps} />
      <p className="m-0 mb-8 flex flex-wrap items-center gap-3 type-meta text-ink-muted">
        {t('ingredients.ticksLine')}
        {ticks.hasTicks && (
          <Button variant="text" size="small" onClick={ticks.clear}>
            {t('ingredients.clearTicks')}
          </Button>
        )}
      </p>
      {fields.story_behind !== undefined && (
        <aside
          aria-labelledby="how-to-story-behind"
          className="mb-8 rounded-card border border-border bg-surface px-5 py-4"
        >
          <h2 id="how-to-story-behind" className="m-0 mb-2 type-subheading text-ink-heading">
            {t('storyBehind')}
          </h2>
          <p className="m-0 type-long whitespace-pre-line">{fields.story_behind}</p>
          <p className="m-0 mt-2 type-meta text-ink-muted">{props.writerName}</p>
        </aside>
      )}
    </div>
  );
}
