/**
 * ChapterHistoryBox: History's right column (NEWLOOK-7b, board D20): a white box with the
 * version's moment as its eyebrow ("YESTERDAY, 21:40"), what it is ("Published · what readers saw
 * until today"), the switch "Show this version only", the page's one raspberry button "Restore
 * this version", the quiet "Copy its text" and the note "Now stays as a version, so nothing is
 * lost. Readers see a restored version only after Publish."
 * With Now picked, the box says only what Now is.
 * In a recipe or a how-to guide, a version without its boxes (kept before S1-E3-18, or written in
 * another layout) can't come back: the box says so in place of the button, and its text can still
 * be copied.
 * Who uses it: ChapterHistoryView. What it calls: Switch, copyText; Restore calls back to the
 * page, which keeps the editor's text.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { Switch } from '@/components/ui/Switch';
import { copyText } from '@/features/sharing/lib/clipboard';

import type { ChapterVersionSummary } from '../api/chapterHistory';
import type { ChapterHistoryState } from '../hooks/useChapterHistory';
import { markdownToPlainText } from '../lib/chapterMarkdown';
import { versionDescription } from '../lib/versionDescription';
import { versionMoment } from '../lib/versionMoment';
import { useEditorTranslation } from '../registerEditorTranslations';

/** Why a restore didn't happen, as History says it. */
export type RestoreProblem =
  'conflict' | 'notActive' | 'notFound' | 'notSaved' | 'noBoxes' | 'failed';

/** What the box needs. */
export interface ChapterHistoryBoxProps {
  history: ChapterHistoryState;
  /** True while the chapter is published, for "what readers see now". */
  isPublished: boolean;
  /** True when the version has no boxes for this recipe or guide, so it can't be restored. */
  isMissingBoxes: boolean;
  isRestoring: boolean;
  restoreProblem: RestoreProblem | null;
  onRestore: (version: ChapterVersionSummary) => void;
}

/** "Copy its text" and the line that says whether it worked. */
function CopyButton({ text }: { text: string | null }) {
  const { t } = useEditorTranslation();
  const [result, setResult] = useState<'copied' | 'copyFailed' | null>(null);
  async function copy() {
    if (text === null) return;
    setResult((await copyText(text)) ? 'copied' : 'copyFailed');
  }
  return (
    <>
      <Button
        variant="secondary"
        className="h-auto min-h-11 w-full py-2 text-center whitespace-normal"
        onClick={() => void copy()}
      >
        <ActionIcon name="copy" size={18} />
        {t('history.copy')}
      </Button>
      <p aria-live="polite" className="m-0 type-meta text-ink-muted empty:hidden">
        {result === null ? '' : t(`history.${result}`)}
      </p>
    </>
  );
}

/** "Restore this version" with its problem line, or why this version can't come back here. */
function RestoreAction(props: ChapterHistoryBoxProps & { version: ChapterVersionSummary }) {
  const { t } = useEditorTranslation();
  if (props.isMissingBoxes) return <Notice tone="info">{t('history.problems.noBoxes')}</Notice>;
  return (
    <>
      <Button
        className="h-auto min-h-11 w-full py-2 text-center whitespace-normal"
        isLoading={props.isRestoring}
        onClick={() => props.onRestore(props.version)}
      >
        {t('history.restore')}
      </Button>
      {props.restoreProblem !== null && (
        <Notice tone="error">{t(`history.problems.${props.restoreProblem}`)}</Notice>
      )}
    </>
  );
}

/** The box for a version: what it is, the switch, Restore, Copy and the note. */
function VersionActions(props: ChapterHistoryBoxProps & { version: ChapterVersionSummary }) {
  const { t } = useEditorTranslation();
  const { history } = props;
  const text = history.chosenText === null ? null : markdownToPlainText(history.chosenText.body);
  return (
    <>
      <div className="flex items-center justify-between gap-3">
        <span aria-hidden="true" className="type-label font-semibold text-ink-heading">
          {t('history.showOnly')}
        </span>
        <Switch
          label={t('history.showOnly')}
          isOn={history.isShowingOnly}
          onToggle={() => history.setShowingOnly(!history.isShowingOnly)}
        />
      </div>
      <RestoreAction {...props} />
      <CopyButton text={text} />
      {!props.isMissingBoxes && (
        <p className="m-0 type-meta text-ink-muted">{t('history.restoreNote')}</p>
      )}
    </>
  );
}

/**
 * Renders the box.
 *
 * @returns the white box beside the paper
 */
export function ChapterHistoryBox(props: ChapterHistoryBoxProps) {
  const { t, i18n } = useEditorTranslation();
  const version = props.history.chosen;
  const heading =
    version === null ? t('history.now') : versionMoment(version.createdAt, i18n.language);
  return (
    <section
      aria-labelledby="history-box-heading"
      className="flex flex-col gap-4 self-start rounded-card border border-border bg-editor-paper p-5"
    >
      <h2 id="history-box-heading" className="eyebrow m-0">
        {heading}
      </h2>
      <p className="m-0 type-body text-ink-heading">
        {version === null
          ? t('history.nowBox')
          : versionDescription(t, i18n.language, {
              version,
              versions: props.history.versions,
              isPublished: props.isPublished,
            })}
      </p>
      {version !== null && <VersionActions {...props} version={version} />}
    </section>
  );
}
