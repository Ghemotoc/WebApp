/**
 * TryReaderSample: the working part of the Read page's try box (S1-E11-94). The choices are the
 * reader's own: Paper, Typeface and Text size are the reader's settings bar (ReadingSettingsBarGroups)
 * and the passage takes its look from the same functions as a chapter (readingPageFor and
 * readingTextStyle), so the box can't show something the reader doesn't do.
 *
 * The choices live in this tab only (useTriedValue): they stay when the language changes and are
 * gone after a reload. They never touch the visitor's or the member's saved reading settings.
 * Who shows it: TryReaderBlock (a lazy chunk). What it calls: the reader's setting groups and
 * styles, useTriedValue and useWebsiteLink.
 */
import { useId, useState, type CSSProperties } from 'react';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import {
  defaultReadingSettings,
  type ReadingFont,
  type ReadingPaper,
  type ReadingSettings,
} from '@/features/reading/api/readingSettings';
import {
  PaperChoice,
  TextSizeGroup,
  TypefaceGroup,
} from '@/features/reading/components/ReadingSettingsBarGroups';
import { readingPageFor } from '@/features/reading/hooks/useReadingLook';
import {
  deviceTextSize,
  readingTextStyle,
  readRootFontSize,
} from '@/features/reading/lib/readingStyle';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { safeLandingLink } from '@/schemas/landingPages';

import { useTriedValue } from '../../hooks/useTriedValue';

/** The line the bookmark waits on at first: the third, as the drawing has it. */
const FIRST_MARKED = '2';

/** What the box needs: its key in this tab's memory and its words. */
interface TryReaderSampleProps {
  sampleKey: string;
  title: string;
  lines: readonly string[];
  hint: string;
  linkLabel: string;
  chapterPath: string;
}

/**
 * The reading settings of this box: the reader's defaults with what the visitor picked here.
 *
 * @param sampleKey - the box's key in this tab's memory
 * @returns the settings and the function that changes them
 */
function useTriedSettings(sampleKey: string) {
  const [paper, setPaper] = useTriedValue(`${sampleKey}-paper`, defaultReadingSettings.paper);
  const [font, setFont] = useTriedValue(`${sampleKey}-font`, defaultReadingSettings.font);
  // An empty size follows the device, as in the reader.
  const [size, setSize] = useTriedValue(`${sampleKey}-size`, '');
  const settings: ReadingSettings = {
    ...defaultReadingSettings,
    // Only change() below writes these two, always with one of the reader's own choices.
    paper: paper as ReadingPaper,
    font: font as ReadingFont,
    textSize: size === '' ? null : Number(size),
  };
  /** Keeps what changed. */
  function change(changes: Partial<ReadingSettings>) {
    if (changes.paper !== undefined) setPaper(changes.paper);
    if (changes.font !== undefined) setFont(changes.font);
    if (changes.textSize !== undefined) setSize(String(changes.textSize ?? ''));
  }
  return { settings, change };
}

/**
 * One line of the passage: a button that takes the bookmark.
 *
 * @returns the button, pressed and with the bookmark beside it when it is the marked line
 */
function PassageLine(props: {
  words: string;
  isMarked: boolean;
  hintId: string;
  onMark: () => void;
}) {
  return (
    <button
      type="button"
      aria-pressed={props.isMarked}
      aria-describedby={props.hintId}
      onClick={props.onMark}
      className="grid w-full cursor-pointer grid-cols-[24px_minmax(0,1fr)] items-start gap-2 rounded-field px-1 py-1 text-left wrap-anywhere text-inherit hover:bg-tint sm:gap-4"
    >
      {/* The bookmark stands beside the first row of its line, whatever the text's size. */}
      <span className="flex h-[1lh] items-center text-accent">
        {props.isMarked && <ActionIcon name="bookmark" size={24} isFilled />}
      </span>
      {props.words}
    </button>
  );
}

/** What the setting groups need: the picks, their change and the device's own text size. */
interface SampleSettingsProps {
  settings: ReadingSettings;
  change: (changes: Partial<ReadingSettings>) => void;
  deviceSize: number;
}

/**
 * The reader's own Paper, Typeface and Text size, one beside the other where they fit.
 *
 * @returns the three groups
 */
function SampleSettings({ settings, change, deviceSize }: SampleSettingsProps) {
  return (
    <div className="flex flex-wrap items-center gap-x-6 gap-y-3">
      <PaperChoice value={settings.paper} onChange={(paper) => change({ paper })} />
      <TypefaceGroup settings={settings} change={change} />
      <TextSizeGroup settings={settings} change={change} deviceSize={deviceSize} />
    </div>
  );
}

/** What the box's last row needs. */
interface SampleFooterProps {
  hintId: string;
  hint: string;
  linkLabel: string;
  chapterPath: string;
}

/**
 * What a press on a line does, and the button that opens the whole chapter.
 *
 * @returns the row; its hint describes every line of the passage
 */
function SampleFooter({ hintId, hint, linkLabel, chapterPath }: SampleFooterProps) {
  const linkTo = useWebsiteLink();
  return (
    <div className="flex flex-wrap items-center justify-between gap-3">
      <p id={hintId} className="m-0 type-meta text-ink-muted">
        {hint}
      </p>
      <Link
        to={linkTo(safeLandingLink(chapterPath))}
        className={buttonClassName({ variant: 'secondary' })}
      >
        {linkLabel}
      </Link>
    </div>
  );
}

/**
 * Renders the box.
 *
 * @returns the section, named by the chapter's title
 */
export default function TryReaderSample({
  sampleKey,
  title,
  lines,
  hint,
  linkLabel,
  chapterPath,
}: TryReaderSampleProps) {
  const id = useId();
  const { settings, change } = useTriedSettings(sampleKey);
  const [marked, setMarked] = useTriedValue(`${sampleKey}-line`, FIRST_MARKED);
  // The device's own size is read once, as the reader does when a chapter opens.
  const [deviceSize] = useState(() => deviceTextSize(readRootFontSize(), window.innerWidth));
  // Step 1: the paper's colors (Black brings the night colors with it) and the text's look.
  const page = readingPageFor(settings.paper);
  const paperClass = page.className.split(' ').filter((name) => name !== 'tmc-reading-page');
  const textStyle: CSSProperties = readingTextStyle(settings, deviceSize);
  return (
    <section
      aria-labelledby={`${id}-title`}
      data-theme={page.dataTheme}
      className={`flex min-h-[740px] min-w-0 flex-col gap-6 rounded-card bg-paper p-4 text-ink sm:p-6 lg:min-h-[540px] ${paperClass.join(' ')}`}
    >
      {/* Step 2: the reader's own settings. */}
      <SampleSettings settings={settings} change={change} deviceSize={deviceSize} />
      {/* Step 3: the passage. data-story-text marks the reader's own type for the look check. */}
      <div className="mx-auto flex w-full max-w-[720px] grow flex-col gap-2">
        {/* The title starts where the lines' words do: past the bookmark's place. */}
        <div className="px-1">
          <h2 id={`${id}-title`} className="m-0 pl-8 type-heading text-ink-heading sm:pl-10">
            {title}
          </h2>
        </div>
        <div
          data-story-text=""
          className="tmc-chapter-text--reader"
          data-reading-font={settings.font}
          role="group"
          aria-labelledby={`${id}-title`}
          style={textStyle}
        >
          {lines.map((words, place) => (
            <PassageLine
              key={words}
              words={words}
              isMarked={String(place) === marked}
              hintId={`${id}-hint`}
              onMark={() => setMarked(String(place))}
            />
          ))}
        </div>
      </div>
      {/* Step 4: what a press does, and the whole chapter. */}
      <SampleFooter
        hintId={`${id}-hint`}
        hint={hint}
        linkLabel={linkLabel}
        chapterPath={chapterPath}
      />
    </section>
  );
}
