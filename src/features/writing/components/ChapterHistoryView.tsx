/**
 * ChapterHistoryView: the chapter editor in History (NEWLOOK-7b, board D20): the versions on the
 * left, the paper comparing the chosen version with Now in the middle, and the version's box on
 * the right, in the editor's own three columns. The editor itself stays on the page, hidden, so
 * "Back to writing" returns to the text and the caret as they were.
 * Who uses it: ChapterEditorPage. What it calls: ChapterHistoryVersions, ChapterHistoryPaper and
 * ChapterHistoryBox.
 */
import type { ChapterVersionSummary } from '../api/chapterHistory';
import type { ChapterLayout } from '../api/chapters';
import type { ChapterHistoryState } from '../hooks/useChapterHistory';
import { lacksBoxes } from '../lib/versionBoxes';

import { ChapterHistoryBox, type RestoreProblem } from './ChapterHistoryBox';
import { ChapterHistoryPaper } from './ChapterHistoryPaper';
import { ChapterHistoryVersions } from './ChapterHistoryVersions';

/** What the view needs. */
export interface ChapterHistoryViewProps {
  history: ChapterHistoryState;
  /** The title, the plain text and the word count on screen now. */
  nowTitle: string;
  nowText: string;
  wordCount: number;
  /** The story's language (RTL-1). */
  language: string;
  /** The chapter's layout: a recipe or a guide takes back only a version with its boxes. */
  layout: ChapterLayout;
  isPublished: boolean;
  isRestoring: boolean;
  restoreProblem: RestoreProblem | null;
  onRestore: (version: ChapterVersionSummary) => void;
  /** The editor's three-column grid classes, so History lines up with the editor. */
  columnClassName: string;
}

/**
 * Renders History.
 *
 * @returns the three columns
 */
export function ChapterHistoryView(props: ChapterHistoryViewProps) {
  const { chosenText } = props.history;
  return (
    <div className={props.columnClassName}>
      <ChapterHistoryVersions history={props.history} wordCount={props.wordCount} />
      <ChapterHistoryPaper
        history={props.history}
        nowTitle={props.nowTitle}
        nowText={props.nowText}
        language={props.language}
      />
      <ChapterHistoryBox
        history={props.history}
        isPublished={props.isPublished}
        isMissingBoxes={chosenText !== null && lacksBoxes(chosenText.layoutFields, props.layout)}
        isRestoring={props.isRestoring}
        restoreProblem={props.restoreProblem}
        onRestore={props.onRestore}
      />
    </div>
  );
}
