/**
 * ReadingSettingsBarGroups: the groups on the reader's settings bar, in the board's order: Text
 * size, Typeface, Paper and Night mode (board B04-ReaderSettings, kit `.aarow .grp`; bundle
 * NEWLOOK-5b, replacing the side-column panel rows of BOOKS B04).
 *
 * Each group is its name in Inter 600 13/18 beside its control, 12 px apart. Text size is A− and
 * A+ either side of the size in px; Typeface and Paper are small segmented tracks (each typeface
 * named in its own letters where the board draws it so, each paper with its swatch); Night mode is
 * the site's own night switch, the same one as the footer's button. Every change shows on the
 * chapter at once and is remembered (useReadingSettings): on the account when signed in, in the
 * browser when not.
 * Who uses it: ReadingSettingsBar, ReadingSettingsMoreRow (BarGroup, BarSwitch) and the Read page's
 * try box (TryReaderSample, S1-E11-94), which keeps its picks to itself.
 * What it calls: CompactSegments, Switch, useChapterPaper and useNightMode.
 */
import type { ReactNode } from 'react';

import { CompactSegments } from '@/components/ui/CompactSegments';
import { Switch } from '@/components/ui/Switch';
import { useNightMode } from '@/features/theme/hooks/useNightMode';

import type { ReadingFont, ReadingPaper, ReadingSettings } from '../api/readingSettings';
import { pickPaperForChapter, useChapterPaper } from '../hooks/useChapterPaper';
import { largestTextSize, smallestTextSize } from '../lib/readingStyle';
import { useReadingSettingsTranslation } from '../registerReadingSettingsTranslations';

/** The choices in the board's order. */
const papers: ReadingPaper[] = ['white', 'sepia', 'grey', 'black'];
const typefaces: ReadingFont[] = ['serif', 'sans', 'dyslexia_friendly', 'atkinson_hyperlegible'];

/** What a group of settings needs. */
export interface BarGroupProps {
  settings: ReadingSettings;
  change: (changes: Partial<ReadingSettings>) => void;
}

/**
 * One group: the setting's name beside its control (kit .grp and .lab). The name is hidden from
 * screen readers, because the control carries the same name.
 *
 * @returns the group
 */
export function BarGroup({ label, children }: { label: string; children: ReactNode }) {
  return (
    <div className="flex min-w-0 flex-wrap items-center gap-3">
      <span
        aria-hidden="true"
        className="type-meta font-semibold whitespace-nowrap text-ink-heading"
      >
        {label}
      </span>
      {children}
    </div>
  );
}

/**
 * A group whose control is an on and off switch (Night mode, Reading ruler and the like).
 *
 * @returns the group with its switch
 */
export function BarSwitch(props: {
  label: string;
  isOn: boolean;
  onToggle: () => void;
  describedBy?: string;
}) {
  return (
    <BarGroup label={props.label}>
      <Switch
        label={props.label}
        isOn={props.isOn}
        onToggle={props.onToggle}
        describedBy={props.describedBy}
      />
    </BarGroup>
  );
}

/** A step button inside the Text size track: 36 px, the 12 px corner (kit .seg button). */
const stepClass =
  'inline-flex h-9 items-center rounded-field px-3 font-semibold text-ink-heading before:content-[attr(data-glyph)] hover:bg-tint aria-disabled:cursor-not-allowed aria-disabled:opacity-60';

/**
 * Text size: A− and A+ either side of the size, one pixel a press, from 14 to 28 px. Until the
 * reader presses one, the size follows the device (More options › Use the device's size).
 *
 * @returns the Text size group
 */
export function TextSizeGroup({
  settings,
  change,
  deviceSize,
}: BarGroupProps & { deviceSize: number }) {
  const { t } = useReadingSettingsTranslation();
  const size = settings.textSize ?? deviceSize;
  const isSmallest = size <= smallestTextSize;
  const isLargest = size >= largestTextSize;
  // A press at either end does nothing, so the button says it can't go further (aria-disabled
  // keeps it in the Tab order, where the reader hears why). The drawn "A−" and "A+" are a picture
  // of the action, drawn from data-glyph by CSS rather than written as text: written text would
  // have to be part of the name (axe label-content-name-mismatch, WCAG 2.5.3), and the names say
  // what the buttons do.
  const step = (by: number, isAtEnd: boolean) => {
    if (!isAtEnd) change({ textSize: size + by });
  };
  return (
    <BarGroup label={t('settings.textSize')}>
      <div
        role="group"
        aria-label={t('settings.textSize')}
        className="inline-flex items-center gap-1 rounded-field border border-control-border bg-field p-1"
      >
        <button
          type="button"
          aria-label={t('settings.smallerText')}
          data-glyph={t('settings.smallerSample')}
          aria-disabled={isSmallest}
          onClick={() => step(-1, isSmallest)}
          className={`${stepClass} type-meta`}
        ></button>
        <span
          aria-live="polite"
          className="px-2 type-meta font-semibold whitespace-nowrap text-ink-heading"
        >
          {t('settings.textSizeValue', { size })}
        </span>
        <button
          type="button"
          aria-label={t('settings.largerText')}
          data-glyph={t('settings.largerSample')}
          aria-disabled={isLargest}
          onClick={() => step(1, isLargest)}
          className={`${stepClass} type-subheading font-body`}
        ></button>
      </div>
    </BarGroup>
  );
}

/**
 * Typeface: Literata (the default, drawn in its own letters), Inter, OpenDyslexic or Atkinson.
 *
 * @returns the Typeface group
 */
export function TypefaceGroup({ settings, change }: BarGroupProps) {
  const { t } = useReadingSettingsTranslation();
  const options = typefaces.map((value) => ({
    value,
    label: t(`settings.typefaces.${value}`),
    // Board B04: only Literata shows in its own letters; the others are in Inter.
    labelClassName: value === 'serif' ? 'font-story' : undefined,
  }));
  return (
    <BarGroup label={t('settings.typeface')}>
      <CompactSegments
        legend={t('settings.typeface')}
        name="reading-typeface"
        options={options}
        value={settings.font}
        onChange={(value) => change({ font: value })}
      />
    </BarGroup>
  );
}

/**
 * The four papers, each with its swatch, and the pick reported upwards.
 *
 * @returns the Paper group
 */
export function PaperChoice(props: {
  value: ReadingPaper;
  onChange: (paper: ReadingPaper) => void;
}) {
  const { t } = useReadingSettingsTranslation();
  const options = papers.map((value) => ({
    value,
    label: t(`settings.papers.${value}`),
    // The swatch is the paper's own colour (styles/index.css), so it says nothing to a screen reader.
    before: <span aria-hidden="true" className={`tmc-paper-swatch tmc-paper-swatch--${value}`} />,
  }));
  return (
    <BarGroup label={t('settings.paper')}>
      <CompactSegments
        legend={t('settings.paper')}
        name="reading-paper"
        options={options}
        value={props.value}
        onChange={props.onChange}
      />
    </BarGroup>
  );
}

/**
 * Paper: White, Sepia, Grey or Black. While Night by the clock has turned
 * the chapter Black, a pick counts for this chapter only, so the usual paper stays as it was.
 *
 * @returns the Paper group
 */
export function PaperGroup({
  settings,
  change,
  chapterCode,
}: BarGroupProps & { chapterCode: string }) {
  const { paper, isClockNight } = useChapterPaper(settings, chapterCode);
  const pick = (picked: ReadingPaper) => {
    // While the clock decides, the pick wins until the next chapter; otherwise it is the usual paper.
    if (isClockNight) pickPaperForChapter(chapterCode, picked);
    else change({ paper: picked });
  };
  return <PaperChoice value={paper} onChange={pick} />;
}

/**
 * Night mode: the site's own night mode, so the whole page goes dark, the paper too.
 *
 * @returns the Night mode group
 */
export function NightModeGroup() {
  const { t } = useReadingSettingsTranslation();
  const { isNightOn, toggle } = useNightMode();
  return (
    <>
      <BarSwitch
        label={t('settings.nightMode')}
        isOn={isNightOn}
        onToggle={toggle}
        describedBy="reading-night-mode-hint"
      />
      {/* The board shows no hint; screen readers still hear what the switch covers. */}
      <span id="reading-night-mode-hint" className="sr-only">
        {t('settings.nightModeHint')}
      </span>
    </>
  );
}
