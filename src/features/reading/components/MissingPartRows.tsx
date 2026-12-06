/**
 * MissingPartRows: the greyed-out rows of a classic's contents for the parts that aren't in the
 * library (boards B21-ClassicMissing and B22-ReaderContents; Robert, 1 Dec 2026: missing parts
 * stay in their place, greyed out and unselectable; redrawn to the new look's `.chl` rows in
 * NEWLOOK-5a).
 *
 * MissingPartRow: one part, greyed out: its number, its title and "Not in the library" on the
 * right. It is plain text, never a link or a button, so nothing can open it and Tab passes it by.
 * MissingRunRow: three or more parts in a row, folded into one row ("Ghazal 5 to Ghazal 11" with
 * "7 not in the library" under it) and a small quiet "Show 7", which lists them one by one.
 * MissingPartsSwitch: "Show missing parts" and its switch, on by default (kit `.sw-row`).
 * Who uses it: ClassicContentsList (story page) and ReaderMissingContents (reader's Contents).
 * What it calls: nothing; the rows come from lib/missingParts.ts.
 */
import { useTranslation } from 'react-i18next';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Switch } from '@/components/ui/Switch';

import {
  chapterNumberClass,
  chapterRightClass,
  greyedChapterRowClass,
} from '../lib/chapterRowClasses';

/** What one missing part needs. */
interface MissingPartRowProps {
  title: string;
  /** The part's number in the whole work, shown in the number column. */
  partNumber: number;
}

/** One missing part: its number, its title and "Not in the library", greyed out. */
export function MissingPartRow({ title, partNumber }: MissingPartRowProps) {
  const { t } = useTranslation('reading');
  return (
    <li data-missing-part className={greyedChapterRowClass}>
      <span className={chapterNumberClass}>{partNumber}</span>
      <span className="min-w-0 flex-1 break-words">{title}</span>
      <span className={chapterRightClass}>{t('missingParts.notInLibrary')}</span>
    </li>
  );
}

/** What a folded run needs. */
interface MissingRunRowProps {
  /** The run's titles, in order (three or more). */
  titles: string[];
  /** Opens the run, so its parts show one by one. */
  onOpen: () => void;
}

/** Three or more missing parts in a row, folded, with "Show N" to list them (kit `.chfold`). */
export function MissingRunRow({ titles, onOpen }: MissingRunRowProps) {
  const { t } = useTranslation('reading');
  const first = titles[0] ?? '';
  const last = titles[titles.length - 1] ?? '';
  const count = titles.length;
  return (
    <li data-missing-run className={greyedChapterRowClass}>
      {/* The fold has no number of its own: the column stays empty, as drawn. */}
      <span className={chapterNumberClass} />
      <span className="flex min-w-0 flex-1 flex-col break-words">
        {t('missingParts.runTitle', { first, last })}
        <span className="type-meta">{t('missingParts.runCount', { count })}</span>
      </span>
      {/* The name starts with the visible "Show 7" (WCAG 2.5.3) and names the run, so it is clear
          out of context (WCAG 2.4.4). */}
      <button
        type="button"
        onClick={onOpen}
        aria-label={t('missingParts.showRunLabel', { count, first, last })}
        className={buttonClassName({ variant: 'secondary', size: 'sm' }, 'shrink-0')}
      >
        {t('missingParts.showRun', { count })}
      </button>
    </li>
  );
}

/** What the switch row needs. */
interface MissingPartsSwitchProps {
  isOn: boolean;
  onToggle: () => void;
}

/** "Show missing parts" and its switch (B21, B22; kit `.sw-row`). */
export function MissingPartsSwitch({ isOn, onToggle }: MissingPartsSwitchProps) {
  const { t } = useTranslation('reading');
  return (
    <div className="flex items-center justify-between gap-4 py-2">
      <span className="type-body font-semibold text-ink">{t('missingParts.switchLabel')}</span>
      <Switch label={t('missingParts.switchLabel')} isOn={isOn} onToggle={onToggle} />
    </div>
  );
}
