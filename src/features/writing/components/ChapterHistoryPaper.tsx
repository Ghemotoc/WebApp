/**
 * ChapterHistoryPaper: History's paper (NEWLOOK-7b, board D20). The same white paper as the
 * editor, with the formatting bar's History button pressed at its top (a press goes back to
 * writing), the title, and the chapter compared word by word: the words only the earlier version
 * has struck through, the words only the text of now has underlined. Its foot reads "Added 11
 * words · Removed 4 words" on the left and "Comparing Yesterday, 21:40 with Now" on the right.
 *
 * "Show this version only" swaps the comparison for the earlier version's own words, unmarked;
 * Now picked in the list shows the text of now alone. The formatting buttons stay out of History:
 * nothing here can be edited (docs/board-fixes.md, D20).
 * Who uses it: ChapterHistoryView. What it calls: wordDiff, markdownToPlainText, versionMoment.
 */
import { useMemo } from 'react';

import { Notice } from '@/components/ui/Notice';
import { languageAttributes } from '@/lib/text-direction';

import type { ChapterHistoryState } from '../hooks/useChapterHistory';
import { markdownToPlainText } from '../lib/chapterMarkdown';
import { versionMoment } from '../lib/versionMoment';
import { paragraphsOf, wordDiff, type DiffParagraph, type WordDiff } from '../lib/wordDiff';
import { useEditorTranslation } from '../registerEditorTranslations';

import { HistoryButton } from './HistoryButton';

/** What the paper needs. */
export interface ChapterHistoryPaperProps {
  history: ChapterHistoryState;
  /** The title and the plain text on screen now. */
  nowTitle: string;
  nowText: string;
  /** The story's language, which the title and text are written in (RTL-1). */
  language: string;
}

/** One paragraph of the comparison: its runs as plain, struck or underlined words. */
function ComparedParagraph({ paragraph }: { paragraph: DiffParagraph }) {
  return (
    <p>
      {paragraph.map((part, index) => {
        const key = `${index}-${part.kind}`;
        if (part.kind === 'removed') {
          return (
            <del key={key} className="tmc-history-removed">
              {part.text}
            </del>
          );
        }
        if (part.kind === 'added') {
          return (
            <ins key={key} className="tmc-history-added">
              {part.text}
            </ins>
          );
        }
        return <span key={key}>{part.text}</span>;
      })}
    </p>
  );
}

/** Plain paragraphs, for Now alone and for "Show this version only". */
function PlainParagraphs({ text }: { text: string }) {
  return (
    <>
      {paragraphsOf(text).map((paragraph, index) => (
        <p key={index}>{paragraph}</p>
      ))}
    </>
  );
}

/** The foot: the counts with their legend, and what is compared with what. */
function PaperFoot(props: { diff: WordDiff | null; moment: string | null }) {
  const { t } = useEditorTranslation();
  return (
    <div className="flex flex-wrap justify-between gap-4 border-t border-hairline px-6 py-3 type-meta text-ink-muted">
      {props.diff !== null && (
        <span>
          <ins className="tmc-history-added">{t('history.added')}</ins>{' '}
          {t('wordCount', { count: props.diff.addedWords })}
          {' · '}
          <del className="tmc-history-removed">{t('history.removed')}</del>{' '}
          {t('wordCount', { count: props.diff.removedWords })}
        </span>
      )}
      {props.moment !== null && <span>{t('history.comparing', { moment: props.moment })}</span>}
    </div>
  );
}

/** What the paper shows: Now alone, the version alone, or the comparison. */
function PaperBody(props: {
  history: ChapterHistoryState;
  nowText: string;
  diff: WordDiff | null;
}) {
  const { t } = useEditorTranslation();
  const { history } = props;
  if (history.chosen === null) return <PlainParagraphs text={props.nowText} />;
  if (history.isTextLoading)
    return <p className="type-meta text-ink-muted">{t('history.textLoading')}</p>;
  if (history.hasTextFailed || history.chosenText === null) {
    return <Notice tone="error">{t('history.textFailed')}</Notice>;
  }
  if (history.isShowingOnly) {
    return <PlainParagraphs text={markdownToPlainText(history.chosenText.body)} />;
  }
  return (
    <>
      {(props.diff?.paragraphs ?? []).map((paragraph, index) => (
        <ComparedParagraph key={index} paragraph={paragraph} />
      ))}
    </>
  );
}

/**
 * Renders the paper.
 *
 * @returns the paper with History's button, the title, the compared text and the foot
 */
export function ChapterHistoryPaper(props: ChapterHistoryPaperProps) {
  const { t, i18n } = useEditorTranslation();
  const { history } = props;
  const versionBody = history.chosenText?.body ?? null;
  // The comparison is worked out once per version, not on every render.
  const diff = useMemo(
    () => (versionBody === null ? null : wordDiff(markdownToPlainText(versionBody), props.nowText)),
    [versionBody, props.nowText],
  );
  const isComparing = history.chosen !== null && !history.isShowingOnly && diff !== null;
  const shownTitle = history.chosen === null ? props.nowTitle : (history.chosenText?.title ?? '');
  const moment =
    history.chosen === null ? null : versionMoment(history.chosen.createdAt, i18n.language);
  return (
    <section
      aria-label={t('history.paperLabel')}
      className="flex min-w-0 flex-col rounded-card border border-border bg-editor-paper text-ink lg:min-h-[888px]"
    >
      <div className="flex items-center justify-center gap-1 p-2 lg:border-b lg:border-hairline">
        <HistoryButton isPressed onClick={history.close} />
      </div>
      <div
        className="flex-1 px-4 py-8 sm:px-8 lg:px-12 lg:pt-12 xl:px-24"
        {...languageAttributes(props.language)}
      >
        <p className="tmc-editor-title m-0 max-w-none text-ink-heading">{shownTitle}</p>
        <div className="tmc-chapter-text tmc-chapter-text--editor tmc-chapter-text--history mt-6">
          <PaperBody history={history} nowText={props.nowText} diff={diff} />
        </div>
      </div>
      <PaperFoot diff={isComparing ? diff : null} moment={moment} />
    </section>
  );
}
