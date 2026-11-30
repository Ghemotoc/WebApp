/**
 * ChapterLookSettings: "How chapters look" in Settings › Reading (bundle READSET-1, board
 * J34-SettingsReading; Robert, 28 Nov 2026: set how chapters look before opening a book).
 *
 * A preview passage on the chosen paper, in the chosen typeface and size, then Paper, Typeface,
 * Text size and Time left. They are the same choices as Aa in the reader and the same store
 * (useReadingSettings: the account when signed in, this browser when signed out), so a change in
 * either place shows in both, on every device. Night mode is not repeated here: it lives in
 * Appearance and in the reader's Aa (the board's "How it acts" note).
 * Who shows it: ReadingSettingsGroup. What it calls: useReadingSettings, readingPageFor and
 * readingTextStyle (the reader's own look), SegmentedControl and TextSizeSlider.
 */
import { useState, type CSSProperties } from 'react';

import { SegmentedControl } from '@/components/ui/SegmentedControl';

import type { ReadingFont, ReadingPaper, ReadingTimeLeftPlace } from '../../api/readingSettings';
import { readingPageFor } from '../../hooks/useReadingLook';
import { useReadingSettings } from '../../hooks/useReadingSettings';
import { deviceTextSize, readingTextStyle, readRootFontSize } from '../../lib/readingStyle';
import { useReadingSettingsTranslation } from '../../registerReadingSettingsTranslations';
import { useSettingsReadingTranslation } from '../../registerSettingsReadingTranslations';
import { TextSizeSlider } from '../TextSizeSlider';

/** The choices in the board's order, the same as Aa's. */
const papers: ReadingPaper[] = ['white', 'sepia', 'grey', 'black'];
const typefaces: ReadingFont[] = ['serif', 'sans', 'dyslexia_friendly', 'atkinson_hyperlegible'];
const timeLeftPlaces: ReadingTimeLeftPlace[] = ['bar', 'page'];

/** The time-left choices' label keys in the readingSettings namespace. */
const timeLeftLabelKey: Record<ReadingTimeLeftPlace, string> = {
  bar: 'settings.timeLeftBar',
  page: 'settings.timeLeftPage',
};

/** What the preview needs: the settings as they stand and the device's own text size. */
interface PreviewProps {
  settings: ReturnType<typeof useReadingSettings>['settings'];
  deviceSize: number;
}

/**
 * The preview: a short passage drawn the way a chapter will be, so every pick shows at once.
 *
 * @returns the preview box
 */
function ChapterPreview({ settings, deviceSize }: PreviewProps) {
  const { t } = useSettingsReadingTranslation();
  // Step 1: the paper's colours, the reader's own (Black brings the night tokens with it).
  const page = readingPageFor(settings.paper);
  const paperClass = page.className.split(' ').filter((name) => name !== 'tmc-reading-page');
  // Step 2: the text's typeface, size and spacing, as the reader works them out.
  const textStyle = readingTextStyle(settings, deviceSize);
  const style: CSSProperties = {
    fontFamily: textStyle.fontFamily,
    fontSize: textStyle.fontSize,
    lineHeight: textStyle.lineHeight,
    letterSpacing: textStyle.letterSpacing,
  };
  return (
    <figure
      data-testid="reading-preview"
      data-theme={page.dataTheme}
      className={['tmc-reading-preview', 'm-0', ...paperClass].join(' ')}
    >
      <figcaption className="eyebrow-type mb-2 opacity-70">{t('chapters.preview')}</figcaption>
      <p className="m-0" style={style}>
        {t('chapters.previewText')}
      </p>
    </figure>
  );
}

/** Time left: the minutes in the chapter bar (the default) or on the page, with its hint. */
function TimeLeftRow(props: {
  value: ReadingTimeLeftPlace;
  onChange: (place: ReadingTimeLeftPlace) => void;
}) {
  const { t } = useReadingSettingsTranslation();
  return (
    <div className="flex flex-col gap-1">
      <SegmentedControl
        legend={t('settings.timeLeft')}
        name="settings-reading-time-left"
        options={timeLeftPlaces.map((value) => ({ value, label: t(timeLeftLabelKey[value]) }))}
        value={props.value}
        onChange={props.onChange}
      />
      <span className="type-meta text-ink-muted">{t('settings.timeLeftHint')}</span>
    </div>
  );
}

/**
 * Renders the section.
 *
 * @returns the "How chapters look" section
 */
export function ChapterLookSettings() {
  const { t } = useSettingsReadingTranslation();
  const { t: tChoices } = useReadingSettingsTranslation();
  const { settings, change, saveFailed } = useReadingSettings();
  // The device's size is read once, as the reader reads it when a chapter opens.
  const [deviceSize] = useState(() => deviceTextSize(readRootFontSize(), window.innerWidth));
  return (
    <section
      id="chapter-look"
      aria-labelledby="chapter-look-heading"
      className="flex scroll-mt-24 flex-col gap-4 border-t border-hairline pt-6"
    >
      <h2 id="chapter-look-heading" className="m-0 type-heading text-ink-heading">
        {t('chapters.heading')}
      </h2>
      <p className="m-0 type-body text-ink-muted">{t('chapters.intro')}</p>
      <ChapterPreview settings={settings} deviceSize={deviceSize} />
      <SegmentedControl
        legend={tChoices('settings.paper')}
        name="settings-reading-paper"
        options={papers.map((value) => ({ value, label: tChoices(`settings.papers.${value}`) }))}
        value={settings.paper}
        onChange={(paper) => change({ paper })}
      />
      <SegmentedControl
        legend={tChoices('settings.typeface')}
        name="settings-reading-typeface"
        options={typefaces.map((value) => ({
          value,
          label: tChoices(`settings.typefaces.${value}`),
        }))}
        value={settings.font}
        onChange={(font) => change({ font })}
      />
      <div className="max-w-[420px]">
        <TextSizeSlider
          chosenSize={settings.textSize}
          deviceSize={deviceSize}
          onChange={(textSize) => change({ textSize })}
        />
      </div>
      <TimeLeftRow value={settings.timeLeft} onChange={(timeLeft) => change({ timeLeft })} />
      {/* The choice still applies here when the account refused it; say so once. */}
      {saveFailed && (
        <p role="alert" className="m-0 type-meta text-destructive">
          {tChoices('settings.saveFailed')}
        </p>
      )}
    </section>
  );
}
