/**
 * EditorSettingsColumn: the chapter editor's right column from 1024 px (board D05; NEWLOOK-7b).
 *
 * Top to bottom, as the board draws it in its 300 px column:
 * - "Chapter settings", a white box: the chapter's Title (the same text as the paper's title field,
 *   so typing in either changes both; Robert, 13 Dec 2026), Kind with its drop-down (KindChoice,
 *   moved here from the paper), Comments as a switch for the whole story (EditorCommentsSwitch;
 *   Robert, 13 Dec 2026: turn comments off from here) and the Story rating, read-only because
 *   Story settings is the one place it changes.
 * - "3 readers waiting", a sky box, while the chapter isn't out yet and someone follows: the
 *   followers new_chapter_audience() tells (the same count as Publish's Tell followers, board D06)
 *   and "They get a ping the moment chapter 4 goes up." The newest reader's question the board
 *   quotes comes with the 7b database part (docs/board-fixes.md, D05).
 * - In a play, its Cast first, above Chapter settings (board D14); in a poem of a book of poems,
 *   This poem alone in place of Chapter settings (board D15).
 * - The chapter's plan (Story Atlas, S1-E17-23), or its button when folded; the board leaves it
 *   out of the first screen, so it opens folded (docs/board-fixes.md, D05).
 * Who uses it: ChapterEditorPage. What it calls: KindChoice, EditorCommentsSwitch and
 * ChapterPlanPanel; the story and
 * the follower count come from the page.
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { ChapterPlanPanel } from '@/features/atlas/components/ChapterPlanPanel';
import type { ChapterUnit } from '@/lib/chapter-kinds';
import { languageAttributes } from '@/lib/text-direction';
import { MAXIMUM_CHAPTER_TITLE_LENGTH } from '@/schemas/chapter';
import { headingInSentence } from '@/lib/wordInSentence';

import type { ChapterLayout, ChapterStatus } from '../api/chapters';
import type { MyStory } from '../api/stories';
import type { ChapterKindState } from '../hooks/useChapterKind';
import { useEditorTranslation } from '../registerEditorTranslations';

import { EditorCommentsSwitch } from './EditorCommentsSwitch';
import { KindChoice } from './KindChoice';

/** What the column needs. */
export interface EditorSettingsColumnProps {
  storySlug: string;
  chapterCode: string;
  chapterStatus: ChapterStatus;
  /** "Chapter 4", or the kind's name (CHAPTER-KINDS). */
  chapterHeading: string;
  kind: ChapterKindState;
  /** The chapter's title: the same value the paper's title field shows. */
  title: string;
  onTitleChange: (title: string) => void;
  /** Saves at once when the field loses the focus, as the paper's title does. */
  onTitleBlur: () => void;
  /** The writer's story, or null while it loads. */
  story: MyStory | null;
  /** How many followers hear when the chapter goes out, or null while it loads. */
  followersToTell: number | null;
  wordCount: number;
  /** A play's Characters or a poem's This poem, or nothing for prose. */
  layoutPanel: ReactNode;
  isPlanOpen: boolean;
  onPlanOpenChange: (isOpen: boolean) => void;
  /** Prose, Poem or Play: a play's or a poem's panel comes first (boards D14, D15). */
  layout: ChapterLayout;
  /** "poem" in a book of poems, else "chapter". */
  unit: ChapterUnit;
}

/**
 * The chapter's title inside Chapter settings. It edits the same value as the paper's title, so
 * whichever field the writer types in, the other follows. Its label is "Title", so the paper's
 * field keeps the one "Chapter title" name on the page.
 *
 * @returns the label and the field
 */
function SettingsTitleField(props: EditorSettingsColumnProps) {
  const { t } = useEditorTranslation();
  return (
    <div className="grid gap-1">
      <label htmlFor="settings-chapter-title" className="type-meta text-ink-muted">
        {t('settingsBox.title')}
      </label>
      <input
        id="settings-chapter-title"
        type="text"
        value={props.title}
        maxLength={MAXIMUM_CHAPTER_TITLE_LENGTH}
        autoComplete="off"
        placeholder={t('titleLabel')}
        {...languageAttributes(props.story?.languageCode ?? 'ro')}
        onChange={(event) => props.onTitleChange(event.target.value)}
        onBlur={props.onTitleBlur}
        className="min-h-11 w-full rounded-field border border-control-border bg-surface px-3 type-body text-ink placeholder:text-ink-muted"
      />
    </div>
  );
}

/** The white Chapter settings box (kit .edbox). */
function ChapterSettingsBox(props: EditorSettingsColumnProps) {
  const { t } = useEditorTranslation();
  const { t: tWriting } = useTranslation('writing');
  const { story } = props;
  return (
    <section
      aria-labelledby="editor-settings-heading"
      className="grid gap-2 rounded-card border border-border bg-editor-paper p-5"
    >
      <h2 id="editor-settings-heading" className="eyebrow m-0 mb-1">
        {t('settingsBox.heading')}
      </h2>
      <SettingsTitleField {...props} />
      <KindChoice {...props.kind} isStacked />
      {story !== null && <EditorCommentsSwitch story={story} />}
      {story !== null && (
        <dl className="m-0 grid gap-2">
          <dt className="type-meta text-ink-muted">{t('settingsBox.rating')}</dt>
          <dd className="m-0 type-body text-ink">{tWriting(`rating.${story.rating}`)}</dd>
        </dl>
      )}
    </section>
  );
}

/** The sky box: the followers waiting for this chapter (kit .edwait). */
function ReadersWaitingBox(props: EditorSettingsColumnProps) {
  const { t, i18n } = useEditorTranslation();
  const count = props.followersToTell;
  // Only before the chapter is out, and only when someone is waiting.
  if (props.chapterStatus === 'published' || count === null || count === 0) return null;
  // "chapter 4" inside the sentence: the heading's first letter in lower case.
  const heading = props.chapterHeading;
  const chapter = headingInSentence(heading, i18n.language);
  return (
    <section
      aria-labelledby="editor-waiting-heading"
      className="grid gap-2 rounded-card bg-card-sky p-5 text-on-card"
    >
      <h2 id="editor-waiting-heading" className="eyebrow m-0 text-on-card">
        {t('waiting.heading', { count })}
      </h2>
      <p className="m-0 type-body">{t('waiting.ping', { chapter })}</p>
    </section>
  );
}

/** The chapter's plan, open beside the paper or folded to its button. */
function PlanPart(props: EditorSettingsColumnProps) {
  const { t } = useEditorTranslation();
  if (props.isPlanOpen) {
    return (
      <ChapterPlanPanel
        slug={props.storySlug}
        chapterCode={props.chapterCode}
        wordCount={props.wordCount}
        onClose={() => props.onPlanOpenChange(false)}
      />
    );
  }
  return (
    <button
      type="button"
      aria-expanded={false}
      onClick={() => props.onPlanOpenChange(true)}
      className={buttonClassName({ variant: 'secondary' }, 'self-start')}
    >
      <ActionIcon name="list" />
      {t('plan.open')}
    </button>
  );
}

/**
 * Renders the column.
 *
 * @returns Chapter settings, the readers waiting, the layout's panel and the plan
 */
export function EditorSettingsColumn(props: EditorSettingsColumnProps) {
  // Board D14: a play's Cast comes first; board D15: a poem in a book of poems shows only "This
  // poem" (a poem has no kind to pick, and the book's settings hold the rest).
  const isLayoutFirst = props.layout !== 'prose';
  const hasSettingsBox = !(props.layout === 'poem' && props.unit === 'poem');
  return (
    <div className="hidden min-w-0 flex-col gap-4 lg:flex">
      {isLayoutFirst && props.layoutPanel}
      {hasSettingsBox && <ChapterSettingsBox {...props} />}
      <ReadersWaitingBox {...props} />
      {!isLayoutFirst && props.layoutPanel}
      <PlanPart {...props} />
    </div>
  );
}
