/**
 * ReadingSettingsBar: what Aa opens, the reader's second bar (board B04-ReaderSettings, kit
 * `.aarow`; bundle NEWLOOK-5b, replacing the panel in the side column or bottom sheet that
 * CALM-5 and BOOKS B04 drew).
 *
 * Board values: a band in the hero colour under the chapter bar's progress line, with a hairline
 * in the hero line colour on top, 12 px above and below and 48 px at the sides from 768 px
 * (16 px below); the groups 12 px apart in height and 32 px across (the board's 28 px rounds to
 * the spacing steps), wrapping on a narrow window. In order: Text size, Typeface, Paper, Night
 * mode, then the quiet small "More options", a spacer, the meta line saying where the settings
 * are kept, and a 36 px × to close. More options opens a second line (ReadingSettingsMoreRow).
 * It is a region named "Reading settings"; opening it moves focus into it, and Escape or × closes
 * it and gives focus back to Aa (WCAG 2.4.3). It never opens on load. Every change shows on the
 * chapter at once and is remembered (useReadingSettings).
 * Who uses it: ChapterReading, through ChapterBar's slot, loaded the first time Aa is pressed so
 * the reader keeps within its script budget (e2e/reader-performance.spec.ts).
 * What it calls: ReadingSettingsBarGroups, ReadingSettingsMoreRow and useReadingSettings.
 */
import { useCallback, useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { cn } from '@/lib/utils';

import { useReadingSettings } from '../hooks/useReadingSettings';
import { useReadingSettingsTranslation } from '../registerReadingSettingsTranslations';

import { CloseIcon } from './ReaderIcons';
import {
  openButtonClass,
  readingSettingsButtonId,
  readingSettingsPanelId,
} from './ReadingSettingsControl';
import {
  NightModeGroup,
  PaperGroup,
  TextSizeGroup,
  TypefaceGroup,
} from './ReadingSettingsBarGroups';
import { ReadingSettingsMoreRow } from './ReadingSettingsMoreRow';

/** The More options line's id, which the button's aria-controls names while it is open. */
const moreRowId = 'reading-settings-more';

/** What the bar needs. */
export interface ReadingSettingsBarProps {
  /** The text size that follows the device. */
  deviceSize: number;
  /** The open chapter, whose paper a pick may change for this chapter only (IDEAS-1 part a). */
  chapterCode: string;
  /** Closes the bar. */
  onClose: () => void;
}

/**
 * Closing: the bar goes, focus goes back to Aa (which stays on the page), and Escape does the
 * same from anywhere on the page while the bar is open.
 *
 * @param onClose - what closes the bar
 * @returns the function × calls
 */
function useCloseToAa(onClose: () => void) {
  const close = useCallback(() => {
    onClose();
    document.getElementById(readingSettingsButtonId)?.focus();
  }, [onClose]);
  useEffect(() => {
    function closeOnEscape(event: KeyboardEvent) {
      if (event.key === 'Escape') close();
    }
    document.addEventListener('keydown', closeOnEscape);
    return () => document.removeEventListener('keydown', closeOnEscape);
  }, [close]);
  return close;
}

/** The line shown only when the account refused a save; the settings still apply here. */
function SaveProblem() {
  const { t } = useReadingSettingsTranslation();
  return (
    <p role="alert" className="m-0 basis-full type-meta text-destructive">
      {t('settings.saveFailed')}
    </p>
  );
}

/**
 * Renders the bar.
 *
 * @returns the region with its groups
 */
export function ReadingSettingsBar({ deviceSize, chapterCode, onClose }: ReadingSettingsBarProps) {
  // The title is Aa's own, so it stays in reading.json; the rest is the bar's namespace.
  const { t: tReading } = useTranslation('reading');
  const { t } = useReadingSettingsTranslation();
  const { settings, isSignedIn, change, saveFailed } = useReadingSettings();
  const [isMoreOpen, setMoreOpen] = useState(false);
  const regionRef = useRef<HTMLElement>(null);
  const close = useCloseToAa(onClose);
  // Opening moves focus into the bar, so the next Tab reaches its first control.
  useEffect(() => regionRef.current?.focus(), []);
  return (
    <section
      ref={regionRef}
      id={readingSettingsPanelId}
      tabIndex={-1}
      aria-label={tReading('settings.title')}
      className="flex flex-wrap items-center gap-x-8 gap-y-3 border-t border-hero-line bg-hero px-4 py-3 outline-none md:px-12"
    >
      <TextSizeGroup settings={settings} change={change} deviceSize={deviceSize} />
      <TypefaceGroup settings={settings} change={change} />
      <PaperGroup settings={settings} change={change} chapterCode={chapterCode} />
      <NightModeGroup />
      <button
        type="button"
        aria-expanded={isMoreOpen}
        aria-controls={isMoreOpen ? moreRowId : undefined}
        onClick={() => setMoreOpen((open) => !open)}
        className={buttonClassName(
          { variant: 'secondary', size: 'small' },
          cn('shrink-0', isMoreOpen && openButtonClass),
        )}
      >
        {t('settings.moreOptions')}
      </button>
      <span aria-hidden="true" className="grow" />
      <span className="type-meta text-ink-muted">
        {isSignedIn ? t('settings.savedEverywhere') : t('settings.savedHere')}
      </span>
      <button
        type="button"
        aria-label={t('settings.close')}
        onClick={close}
        className={buttonClassName(
          { variant: 'secondary', size: 'small' },
          cn('w-9 shrink-0 px-0'),
        )}
      >
        <CloseIcon />
      </button>
      {isMoreOpen && (
        <ReadingSettingsMoreRow
          id={moreRowId}
          settings={settings}
          change={change}
          deviceSize={deviceSize}
        />
      )}
      {saveFailed && <SaveProblem />}
    </section>
  );
}
