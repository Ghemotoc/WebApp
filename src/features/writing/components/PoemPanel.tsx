/**
 * PoemPanel: "This poem", the poem's settings beside the paper (LAYOUTS-4; board D15-EditorPoem,
 * the right column from 1024 px; in the plan's sheet below 1024 px).
 *
 * Board values (NEWLOOK-7b): a white box like Chapter settings; "This poem" in the eyebrow type;
 * "Alignment" over the small Left | Centre track (Centre puts every line in the middle and ignores
 * indents); the count line "11 lines · 3 stanzas · 84 words" sits at the paper's foot from 1024
 * px (here only in the sheet below that); then, over a hairline, the keys:
 * Enter, Enter twice, Tab, Shift+Enter, "[Chorus]", which names a song's stanza (S1-E3-27), (and Esc, then Tab, which leaves the text: WCAG 2.1.2).
 * Since NEWLOOK-7b's database part the box also holds the board's "Line numbers" switch ("Readers
 * see them only when this is on"; the editor always shows them) and "Rating": "Same as the book ·
 * Everyone" or a higher rating, never a lower one, with the note under it (usePoemSettings).
 * Who uses it: ChapterEditorPage. What it calls: CompactSegments, Switch, Select, poemCounts().
 */
import type { Editor } from '@tiptap/react';
import { useId } from 'react';
import { useTranslation } from 'react-i18next';

import { CompactSegments } from '@/components/ui/CompactSegments';
import { Select } from '@/components/ui/Select';
import { Switch } from '@/components/ui/Switch';
import { isForEveryone, ratingChoicesFor, type StoryRating } from '@/schemas/story';

import { poemAlignments, type PoemAlignment } from '../api/chapters';
import type { PoemAlignmentState } from '../hooks/usePoemAlignment';
import type { PoemSettingsState } from '../hooks/usePoemSettings';
import { useRatingsIMayGive } from '../hooks/useRatingsIMayGive';
import type { EditorNode } from '../lib/chapterMarkdown';
import { poemCounts } from '../lib/poemCommands';
import { useEditorTranslation } from '../registerEditorTranslations';

/** The keys box, in the board's order (with Esc added for leaving the text). */
const KEY_ROWS = ['enter', 'enterTwice', 'tab', 'shiftEnter', 'part', 'escape'] as const;

/** What the panel needs. */
export interface PoemPanelProps {
  editor: Editor | null;
  alignment: PoemAlignmentState;
  /** The Line numbers switch and the poem's own rating (board D15). */
  settings: PoemSettingsState;
  /** The book's rating, or null while the story is still loading (the Rating row waits). */
  bookRating: StoryRating | null;
  wordCount: number;
}

/** The Line numbers row: the name and its note on the left, the switch on the right. */
function LineNumbersRow({ settings }: { settings: PoemSettingsState }) {
  const { t } = useEditorTranslation();
  const noteId = useId();
  return (
    <div className="flex w-full items-center gap-3">
      <div className="min-w-0 grow">
        <p className="m-0 type-label text-ink-heading">{t('poem.lineNumbers')}</p>
        <p id={noteId} className="m-0 type-meta text-ink-muted">
          {t('poem.lineNumbersNote')}
        </p>
      </div>
      <Switch
        label={t('poem.lineNumbers')}
        describedBy={noteId}
        isOn={settings.showLineNumbers}
        onToggle={() => settings.changeLineNumbers(!settings.showLineNumbers)}
      />
    </div>
  );
}

/**
 * The Rating drop-down: the book's rating first ("Same as the book · Everyone"), then each higher one
 * the writer may give (useRatingsIMayGive), never a lower one (board D15).
 */
function PoemRatingRow({
  settings,
  bookRating,
}: {
  settings: PoemSettingsState;
  bookRating: StoryRating;
}) {
  const { t } = useEditorTranslation();
  const { t: tWriting } = useTranslation('writing');
  const { ratings } = useRatingsIMayGive();
  const id = useId();
  const noteId = useId();
  // Step 1: the book's rating and the ones above it that the writer may give.
  const choices = ratingChoicesFor(bookRating);
  const lowest = choices.indexOf(bookRating);
  const options = choices
    .filter(
      (rating, index) => index >= lowest && (rating === bookRating || ratings.includes(rating)),
    )
    .map((rating) => ({
      value: rating,
      label:
        rating === bookRating
          ? t('poem.ratingSame', { rating: tWriting(`rating.${rating}`) })
          : tWriting(`rating.${rating}`),
    }));
  // Step 2: the poem's own rating, or the book's when it has none. A poem saved as 13_plus in a
  // book saved as all_ages shows as the book's: both are Everyone (S1-E3-15).
  const own = settings.ownRating ?? bookRating;
  const shownRating = isForEveryone(own) && isForEveryone(bookRating) ? bookRating : own;
  return (
    <div className="flex w-full flex-col items-start gap-2">
      <Select
        id={`poem-rating-${id}`}
        label={t('poem.rating')}
        isLabelAbove
        options={options}
        value={shownRating}
        descriptionId={noteId}
        onChange={(value) => {
          const picked = choices.find((rating) => rating === value);
          if (picked !== undefined) settings.changeRating(picked, bookRating);
        }}
      />
      <p id={noteId} className="m-0 type-meta text-ink-muted">
        {t('poem.ratingNote')}
      </p>
    </div>
  );
}

/** The keys under the settings (board D15). */
function PoemKeysList() {
  const { t } = useEditorTranslation();
  return (
    <dl
      aria-label={t('poem.keysLabel')}
      className="m-0 mt-3 grid grid-cols-[auto_minmax(0,1fr)] gap-x-3 gap-y-2 border-t border-hairline pt-3"
    >
      {KEY_ROWS.map((key) => (
        <div key={key} className="contents">
          <dt className="justify-self-start">
            <kbd className="rounded-full bg-tint px-2 font-body type-meta font-semibold whitespace-nowrap text-ink-heading">
              {t(`poem.keyNames.${key}`)}
            </kbd>
          </dt>
          <dd className="m-0 type-meta text-ink-muted">{t(`poem.keys.${key}`)}</dd>
        </div>
      ))}
    </dl>
  );
}

/**
 * The count line: lines, stanzas and words, worked out from the text on screen.
 *
 * @returns the meta line
 */
export function PoemCountLine({ editor, wordCount }: { editor: Editor | null; wordCount: number }) {
  const { t } = useEditorTranslation();
  const counts = poemCounts((editor?.getJSON() ?? { type: 'doc' }) as EditorNode);
  const parts = [
    t('poem.lines', { count: counts.lines }),
    t('poem.stanzas', { count: counts.stanzas }),
    t('poem.words', { count: wordCount }),
  ];
  return <p className="m-0 type-meta text-ink-muted">{parts.join(' · ')}</p>;
}

/**
 * Renders the panel.
 *
 * @returns the "This poem" box
 */
export function PoemPanel({ editor, alignment, settings, bookRating, wordCount }: PoemPanelProps) {
  const { t } = useEditorTranslation();
  const name = useId();
  const options = poemAlignments.map((value) => ({
    value,
    label: t(`poem.alignments.${value}`),
  }));
  return (
    <aside
      aria-labelledby="poem-panel-heading"
      className="flex flex-col gap-3 rounded-card border border-border bg-editor-paper p-5"
    >
      <h2 id="poem-panel-heading" className="eyebrow m-0">
        {t('poem.panelTitle')}
      </h2>
      {/* Board D15: "Alignment" in the label type over the small Left | Centre track. */}
      <div className="flex flex-col items-start gap-2" aria-busy={alignment.isSaving}>
        <span aria-hidden="true" className="type-label text-ink-heading">
          {t('poem.alignment')}
        </span>
        <CompactSegments<PoemAlignment>
          legend={t('poem.alignment')}
          name={`poem-alignment-${name}`}
          options={options}
          value={alignment.alignment}
          onChange={alignment.change}
        />
      </div>
      <div className="flex flex-col gap-3" aria-busy={settings.isSaving}>
        <LineNumbersRow settings={settings} />
        {bookRating !== null && <PoemRatingRow settings={settings} bookRating={bookRating} />}
      </div>
      {/* The counts sit at the paper's foot from 1024 px; the sheet below shows them here. */}
      <div className="lg:hidden">
        <PoemCountLine editor={editor} wordCount={wordCount} />
      </div>
      <PoemKeysList />
    </aside>
  );
}
