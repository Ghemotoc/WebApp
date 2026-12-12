/**
 * StoryDownloadDialog: "Download <title>" over the Chapters page (bundle NEWLOOK-7a, board D19).
 *
 * Top to bottom, as the board draws it: the title with Close ×, "What" (the whole story with its
 * drafts, the published chapters only, or one chapter), "Format" (Word, PDF or Markdown), the
 * line "4 chapters · 1 footnote · made on this device, nothing is emailed.", then the main button
 * named for the format ("Download Word file") and Cancel. "One chapter" adds a drop-down of the
 * chapters under the choices (the board draws none; docs/board-fixes.md). The counts appear once
 * the data file is read; the button stays pressable throughout and says what is wrong instead
 * (the design books, item 9). Escape and Close × close it (Sheet).
 * Who shows it: ManageChaptersPage. What it calls: Sheet, Select, ButtonRow, useStoryDownload.
 */
import { useState, type FormEvent } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { Sheet } from '@/components/ui/Sheet';

import {
  useMakeStoryDownload,
  useStoryDownloadDocument,
  type StoryDownloadPhase,
} from '../hooks/useStoryDownload';
import {
  storyDownloadCounts,
  type StoryDownloadFormat,
  type StoryDownloadWhat,
} from '../lib/storyDownloadChoice';
import { useDataExportTranslation } from '../registerDataExportTranslations';

import { StoryDownloadRadios } from './StoryDownloadRadios';

/** One chapter in the "One chapter" drop-down. */
export interface StoryDownloadChapterChoice {
  position: number;
  /** As the Chapters page names it: "Chapter 3: Oranges", "Prologue". */
  label: string;
}

/** What the dialog needs. */
export interface StoryDownloadDialogProps {
  isOpen: boolean;
  onClose: () => void;
  story: { id: string; title: string };
  /** The live chapters, first to last. */
  chapters: StoryDownloadChapterChoice[];
}

/** The choices in the order the board lists them. */
const WHAT_CHOICES: StoryDownloadWhat[] = ['whole', 'published', 'chapter'];
const FORMAT_CHOICES: StoryDownloadFormat[] = ['word', 'pdf', 'markdown'];

/**
 * The line under the choices: the counts once known, then the privacy words.
 *
 * @returns "4 chapters · 1 footnote · made on this device, nothing is emailed."
 */
function CountsLine({ counts }: { counts: { chapters: number; footnotes: number } | null }) {
  const { t } = useDataExportTranslation();
  if (counts === null)
    return <p className="m-0 type-meta text-ink-muted">{t('storyDownload.privacyAlone')}</p>;
  const parts = [
    counts.chapters === 0
      ? t('storyDownload.noChapters')
      : t('storyDownload.chapters', { count: counts.chapters }),
  ];
  if (counts.footnotes > 0) parts.push(t('storyDownload.footnotes', { count: counts.footnotes }));
  parts.push(t('storyDownload.privacy'));
  return <p className="m-0 type-meta text-ink-muted">{parts.join(' · ')}</p>;
}

/** The live line under the choices: making the file, or what went wrong. */
function DownloadStatus(props: {
  loadFailed: boolean;
  phase: StoryDownloadPhase;
  isEmpty: boolean;
}) {
  const { t } = useDataExportTranslation();
  return (
    <div aria-live="polite">
      {props.loadFailed && <Notice tone="error">{t('storyDownload.loadFailed')}</Notice>}
      {props.phase === 'failed' && <Notice tone="error">{t('storyDownload.failed')}</Notice>}
      {props.isEmpty && <Notice tone="error">{t('storyDownload.nothing')}</Notice>}
      {props.phase === 'making' && (
        <p role="status" className="m-0 type-body text-ink-muted">
          {t('storyDownload.making')}
        </p>
      )}
    </div>
  );
}

/** The dialog's choices, kept together. */
function useStoryDownloadChoices(chapters: StoryDownloadChapterChoice[]) {
  const [what, setWhat] = useState<StoryDownloadWhat>('whole');
  const [format, setFormat] = useState<StoryDownloadFormat>('word');
  const [pickedPosition, setChapterPosition] = useState<number | null>(null);
  // Until the writer picks one, "One chapter" means the newest, the one most often sent.
  const chapterPosition = pickedPosition ?? chapters.at(-1)?.position ?? null;
  return { what, setWhat, format, setFormat, chapterPosition, setChapterPosition };
}

/** "What", with the chapter drop-down under "One chapter". */
function WhatChoice(props: {
  choices: ReturnType<typeof useStoryDownloadChoices>;
  chapters: StoryDownloadChapterChoice[];
  /** Called on every change, so an old "nothing to download" message goes. */
  onChange: () => void;
}) {
  const { t } = useDataExportTranslation();
  const { choices, chapters } = props;
  return (
    <StoryDownloadRadios
      name="story-download-what"
      legend={t('storyDownload.what')}
      options={WHAT_CHOICES.map((value) => ({ value, label: t(`storyDownload.whats.${value}`) }))}
      value={choices.what}
      onChange={(value) => {
        props.onChange();
        choices.setWhat(value);
      }}
    >
      {choices.what === 'chapter' && chapters.length > 0 && (
        <Select
          id="story-download-chapter"
          label={t('storyDownload.chapter')}
          isLabelVisible
          options={chapters.map((chapter) => ({
            value: String(chapter.position),
            label: chapter.label,
          }))}
          value={String(choices.chapterPosition ?? '')}
          onChange={(value) => {
            props.onChange();
            choices.setChapterPosition(Number(value));
          }}
        />
      )}
    </StoryDownloadRadios>
  );
}

/**
 * Renders the dialog; nothing shows while it is closed.
 *
 * @returns the dialog
 */
export function StoryDownloadDialog({
  isOpen,
  onClose,
  story,
  chapters,
}: StoryDownloadDialogProps) {
  const { t } = useDataExportTranslation();
  const choices = useStoryDownloadChoices(chapters);
  const documentQuery = useStoryDownloadDocument(isOpen);
  const making = useMakeStoryDownload();
  const [isEmpty, setIsEmpty] = useState(false);
  const { what, chapterPosition, format } = choices;
  const choice = { storyId: story.id, what, chapterPosition, format };
  const loaded = documentQuery.data;
  const counts = loaded === undefined ? null : storyDownloadCounts(loaded, choice);

  /** Makes the file, or says why it can't yet. */
  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (loaded === undefined || making.phase === 'making') return;
    // Step 1: nothing to put in the file (no chapter out yet, say): say so beside the button.
    const isNothing = counts !== null && counts.chapters === 0;
    setIsEmpty(isNothing);
    if (isNothing) return;
    // Step 2: make and save it; the dialog closes once the browser has the file.
    if (await making.make(loaded, choice)) onClose();
  }

  return (
    <Sheet
      isOpen={isOpen}
      onClose={onClose}
      title={t('storyDownload.title', { title: story.title })}
      placement="centre"
    >
      <form className="flex flex-col gap-4" noValidate onSubmit={(event) => void submit(event)}>
        <WhatChoice choices={choices} chapters={chapters} onChange={() => setIsEmpty(false)} />
        <StoryDownloadRadios
          name="story-download-format"
          legend={t('storyDownload.format')}
          options={FORMAT_CHOICES.map((value) => ({
            value,
            label: t(`storyDownload.formats.${value}`),
          }))}
          value={choices.format}
          onChange={choices.setFormat}
        />
        <CountsLine counts={counts} />
        <DownloadStatus loadFailed={documentQuery.isError} phase={making.phase} isEmpty={isEmpty} />
        <ButtonRow>
          <Button type="submit" disabled={making.phase === 'making' || loaded === undefined}>
            <ActionIcon name="download" size={20} />
            {t(`storyDownload.buttons.${choices.format}`)}
          </Button>
          <Button type="button" variant="secondary" onClick={onClose}>
            {t('storyDownload.cancel')}
          </Button>
        </ButtonRow>
      </form>
    </Sheet>
  );
}
