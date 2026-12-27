/**
 * ClassicDownloadDialog: "Download <title>" for a reader of a classic (story S1-E5-31, boards B29
 * and B29b).
 *
 * One dialog, one step at a time: the choices, the work with its bar and Stop, then what came of
 * it. It stays open at the end and says the file's name. Closing it, Escape included, ends the work
 * and saves nothing.
 * Who shows it: ClassicDownloadButton. What it calls: useClassicDownloadRun, and one component for
 * each step.
 */
import { useState } from 'react';

import { Sheet } from '@/components/ui/Sheet';
import type { StoryPageData } from '@/features/reading/api/storyPage';
import { useStoryLibraryState } from '@/features/library/hooks/useStoryLibraryState';
import { chapterUnitOf, type ChapterUnit } from '@/lib/chapter-kinds';

import type { ClassicDownloadAnswer } from '../api/classicDownload';
import { useClassicDownloadRun, type ClassicDownloadState } from '../hooks/useClassicDownloadRun';
import { readableChapters } from '../lib/classicBook';
import type { ClassicDownloadChoice } from '../lib/downloadClassic';
import { useClassicDownloadTranslation } from '../registerClassicDownloadTranslations';

import { ClassicDownloadChoices, type ClassicDownloadPicks } from './ClassicDownloadChoices';
import { ClassicDownloadOutcome } from './ClassicDownloadOutcome';
import { ClassicDownloadProgress } from './ClassicDownloadProgress';

/** What the dialog needs. */
interface ClassicDownloadDialogProps {
  story: StoryPageData;
  facts: ClassicDownloadAnswer;
  isOpen: boolean;
  onClose: () => void;
}

/** What each step needs besides the state. */
interface StepProps {
  story: StoryPageData;
  state: ClassicDownloadState;
  unit: ChapterUnit;
  picks: ClassicDownloadPicks;
  onPick: (picks: ClassicDownloadPicks) => void;
  onStart: (choice: ClassicDownloadChoice) => void;
  onStop: () => void;
  onClose: () => void;
}

/** The step the dialog is at. */
function ClassicDownloadStep(props: StepProps) {
  const { state, story, unit } = props;
  if (state.phase === 'choosing') {
    return (
      <ClassicDownloadChoices
        story={story}
        unit={unit}
        noPdf={state.noPdf}
        picks={props.picks}
        onPick={props.onPick}
        onStart={props.onStart}
        onCancel={props.onClose}
      />
    );
  }
  if (state.phase === 'working') {
    const total = state.choice.chapterCode === null ? readableChapters(story).length : 1;
    return (
      <ClassicDownloadProgress
        format={state.choice.format}
        arrived={state.arrived}
        total={total}
        unit={unit}
        onStop={props.onStop}
      />
    );
  }
  return (
    <ClassicDownloadOutcome
      state={state}
      unit={unit}
      onTryAgain={props.onStart}
      onClose={props.onClose}
    />
  );
}

/**
 * Renders the dialog; nothing shows while it is closed.
 *
 * @returns the dialog
 */
export default function ClassicDownloadDialog({
  story,
  facts,
  isOpen,
  onClose,
}: ClassicDownloadDialogProps) {
  const { t } = useClassicDownloadTranslation();
  const run = useClassicDownloadRun(story, facts);
  const { state: libraryState } = useStoryLibraryState(story.slug);
  const [picks, setPicks] = useState<ClassicDownloadPicks>({
    what: 'book',
    chapterCode: null,
    format: 'epub',
  });
  // Until the reader picks one, "One chapter" means the chapter they are in, else the first.
  const chapters = readableChapters(story);
  const placeCode = libraryState?.place?.chapterCode;
  const startsAt = chapters.find((chapter) => chapter.code === placeCode) ?? chapters[0];
  const chapterCode = picks.chapterCode ?? startsAt?.code ?? null;

  /** Closing ends any work, and the dialog opens on its choices the next time. */
  function close() {
    run.stop();
    onClose();
  }

  return (
    <Sheet
      isOpen={isOpen}
      onClose={close}
      title={t('title', { title: story.title })}
      placement="centre"
    >
      <ClassicDownloadStep
        story={story}
        state={run.state}
        unit={chapterUnitOf(story.categorySlug)}
        picks={{ ...picks, chapterCode }}
        onPick={setPicks}
        onStart={(choice) => void run.start(choice)}
        onStop={run.stop}
        onClose={close}
      />
    </Sheet>
  );
}
