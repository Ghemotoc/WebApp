/**
 * PoemPanel: "This poem", the poem's settings beside the paper (LAYOUTS-4; board D15-EditorPoem,
 * the right column from 1024 px; in the plan's sheet below 1024 px).
 *
 * Board values: the box surface; "This poem" in the subheading type; "Alignment" over a two-way
 * choice, Left or Centre (Centre puts every line in the middle and ignores indents); the count
 * line "11 lines · 3 stanzas · 84 words" in the meta type; then, over a hairline, the keys:
 * Enter, Enter twice, Tab, Shift+Enter (and Esc, then Tab, which leaves the text: WCAG 2.1.2).
 * The board's "Line numbers for readers" is marked Later in its note, so it isn't drawn yet.
 * Who uses it: ChapterEditorPage. What it calls: SegmentedControl and poemCounts().
 */
import type { Editor } from '@tiptap/react';
import { useId } from 'react';

import { SegmentedControl } from '@/components/ui/SegmentedControl';

import { poemAlignments, type PoemAlignment } from '../api/chapters';
import type { PoemAlignmentState } from '../hooks/usePoemAlignment';
import type { EditorNode } from '../lib/chapterMarkdown';
import { poemCounts } from '../lib/poemCommands';
import { useEditorTranslation } from '../registerEditorTranslations';

/** The keys box, in the board's order (with Esc added for leaving the text). */
const KEY_ROWS = ['enter', 'enterTwice', 'tab', 'shiftEnter', 'escape'] as const;

/** What the panel needs. */
export interface PoemPanelProps {
  editor: Editor | null;
  alignment: PoemAlignmentState;
  wordCount: number;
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
export function PoemPanel({ editor, alignment, wordCount }: PoemPanelProps) {
  const { t } = useEditorTranslation();
  const name = useId();
  const options = poemAlignments.map((value) => ({
    value,
    label: t(`poem.alignments.${value}`),
  }));
  return (
    <aside
      aria-labelledby="poem-panel-heading"
      className="box-surface flex flex-col gap-3 rounded-card p-6"
    >
      <h2 id="poem-panel-heading" className="m-0 type-subheading text-ink-heading">
        {t('poem.panelTitle')}
      </h2>
      <div aria-busy={alignment.isSaving}>
        <SegmentedControl<PoemAlignment>
          legend={t('poem.alignment')}
          name={`poem-alignment-${name}`}
          options={options}
          value={alignment.alignment}
          onChange={alignment.change}
        />
      </div>
      <PoemCountLine editor={editor} wordCount={wordCount} />
      <PoemKeysList />
    </aside>
  );
}
