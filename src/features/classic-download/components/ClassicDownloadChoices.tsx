/**
 * ClassicDownloadChoices: the first step of the Download dialog: the whole book or one chapter, and
 * EPUB or PDF (story S1-E5-31, boards B29 and B29b).
 *
 * A book whose letters the PDF maker can't draw offers no PDF, and one line says why. The same
 * happens when a finished PDF turned out to miss a letter or to be too long.
 * Who shows it: ClassicDownloadDialog. What it calls: StoryDownloadRadios (the writers' dialog has
 * the same rows), Select and ButtonRow.
 */
import type { FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { StoryDownloadRadios } from '@/features/data-export/components/StoryDownloadRadios';
import type { StoryPageData } from '@/features/reading/api/storyPage';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { languageNameIn } from '@/lib/language-names';

import type { NoPdfAnswer } from '../hooks/useClassicDownloadRun';
import { classicChapterLabel } from '../lib/classicChapterLabel';
import { hasNoPdfFont, readableChapters, type NoPdfReason } from '../lib/classicBook';
import type { ClassicDownloadChoice } from '../lib/downloadClassic';
import { useClassicDownloadTranslation } from '../registerClassicDownloadTranslations';

/** What is ticked in the dialog. */
export interface ClassicDownloadPicks {
  what: 'book' | 'chapter';
  /** The chapter in the drop-down. */
  chapterCode: string | null;
  format: ClassicDownloadChoice['format'];
}

/** What the step needs. */
interface ClassicDownloadChoicesProps {
  story: StoryPageData;
  unit: ChapterUnit;
  /** The choice that turned out to have no PDF, or null. */
  noPdf: NoPdfAnswer | null;
  picks: ClassicDownloadPicks;
  onPick: (picks: ClassicDownloadPicks) => void;
  onStart: (choice: ClassicDownloadChoice) => void;
  onCancel: () => void;
}

/** The choice that the ticks stand for. */
function choiceOf(picks: ClassicDownloadPicks): ClassicDownloadChoice {
  return { chapterCode: picks.what === 'book' ? null : picks.chapterCode, format: picks.format };
}

/** Why this choice has no PDF, or null when it has one. */
function noPdfReasonFor(
  languageCode: string,
  choice: ClassicDownloadChoice,
  noPdf: NoPdfAnswer | null,
): NoPdfReason | null {
  if (hasNoPdfFont(languageCode)) return 'language';
  return noPdf !== null && noPdf.chapterCode === choice.chapterCode ? noPdf.reason : null;
}

/** "What": the whole book or one chapter, with the drop-down under it. */
function WhatChoice({ story, unit, picks, onPick }: ClassicDownloadChoicesProps) {
  const { t } = useClassicDownloadTranslation();
  const { t: tReading } = useTranslation('reading');
  const chapters = readableChapters(story);
  return (
    <StoryDownloadRadios
      name="classic-download-what"
      legend={t('what')}
      options={[
        { value: 'book', label: t('wholeBook') },
        { value: 'chapter', label: t('oneChapter', unitContext(unit)) },
      ]}
      value={picks.what}
      onChange={(what) => onPick({ ...picks, what })}
    >
      {picks.what === 'chapter' && (
        <Select
          id="classic-download-chapter"
          label={t('chapter', unitContext(unit))}
          isLabelVisible
          options={chapters.map((chapter) => ({
            value: chapter.code,
            label: classicChapterLabel(chapter, unit, tReading),
          }))}
          value={picks.chapterCode ?? ''}
          onChange={(chapterCode) => onPick({ ...picks, chapterCode })}
        />
      )}
    </StoryDownloadRadios>
  );
}

/** "Format", and the line that says why there is no PDF. */
function FormatChoice(props: {
  reason: NoPdfReason | null;
  /** True when the PDF was pressed and couldn't be made, so the line is news. */
  isNews: boolean;
  languageCode: string;
  unit: ChapterUnit;
  format: ClassicDownloadPicks['format'];
  onChange: (format: ClassicDownloadPicks['format']) => void;
}) {
  const { t, i18n } = useClassicDownloadTranslation();
  const { reason } = props;
  const formats = reason === null ? (['epub', 'pdf'] as const) : (['epub'] as const);
  const why =
    reason === null
      ? null
      : t(`noPdf.${reason}`, {
          language: languageNameIn(props.languageCode, i18n.language),
          ...unitContext(props.unit),
        });
  return (
    <StoryDownloadRadios
      name="classic-download-format"
      legend={t('format')}
      options={formats.map((value) => ({ value, label: t(`formats.${value}`) }))}
      value={reason === null ? props.format : 'epub'}
      onChange={props.onChange}
    >
      {why !== null &&
        (props.isNews ? (
          <Notice tone="info">{why}</Notice>
        ) : (
          <p className="m-0 type-meta text-ink-muted">{why}</p>
        ))}
    </StoryDownloadRadios>
  );
}

/**
 * Renders the choices.
 *
 * @returns the form with its two buttons
 */
export function ClassicDownloadChoices(props: ClassicDownloadChoicesProps) {
  const { t } = useClassicDownloadTranslation();
  const { story, unit, picks, onPick } = props;
  const choice = choiceOf(picks);
  const reason = noPdfReasonFor(story.languageCode, choice, props.noPdf);
  const format = reason === null ? picks.format : 'epub';

  /** Starts the work with what is ticked. */
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    props.onStart({ ...choice, format });
  }

  return (
    <form className="flex flex-col gap-4" noValidate onSubmit={submit}>
      <WhatChoice {...props} />
      <FormatChoice
        reason={reason}
        isNews={reason === 'letters' || reason === 'length'}
        languageCode={story.languageCode}
        unit={unit}
        format={format}
        onChange={(next) => onPick({ ...picks, format: next })}
      />
      <p className="m-0 type-meta text-ink-muted">
        {t('chapters', {
          count: choice.chapterCode === null ? readableChapters(story).length : 1,
          ...unitContext(unit),
        })}
      </p>
      <ButtonRow>
        <Button type="submit">
          <ActionIcon name="download" size={20} />
          {t(`submit.${format}`)}
        </Button>
        <Button variant="secondary" onClick={props.onCancel}>
          {t('cancel')}
        </Button>
      </ButtonRow>
    </form>
  );
}
