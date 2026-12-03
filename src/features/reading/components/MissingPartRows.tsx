/**
 * MissingPartRows: the greyed-out rows of a classic's contents for the parts that aren't in the
 * library (boards B21-ClassicMissing and B22-ReaderContents; Robert, 1 Dec 2026: missing parts
 * stay in their place, greyed out and unselectable).
 *
 * MissingPartRow: one part, a dashed circle, its title and "Not in the library". It is plain
 * text, never a link or a button, so nothing can open it and Tab passes it by.
 * MissingRunRow: three or more parts in a row, folded into one row ("Ghazal 5 to Ghazal 11",
 * "7 not in the library") with "Show 7", which lists them one by one.
 * MissingPartsSwitch: "Show missing parts", on by default, with its hint linked to the switch.
 * Who uses it: ClassicContentsList (story page) and ChapterContentsPlace (reader's Contents).
 * What it calls: nothing; the rows come from lib/missingParts.ts.
 */
import { useId } from 'react';
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Switch } from '@/components/ui/Switch';

/** The classes a missing row shares: greyed out, with the hairline between rows. */
const rowClasses = 'flex items-start gap-3 border-t border-hairline py-3 text-ink-muted';

/** One missing part: its title and "Not in the library", greyed out. */
export function MissingPartRow({ title }: { title: string }) {
  const { t } = useTranslation('reading');
  return (
    <li data-missing-part className={rowClasses}>
      <ActionIcon name="missing" size={20} className="shrink-0" />
      <span className="flex min-w-0 flex-col gap-1">
        <span className="type-body leading-5 font-semibold break-words">{title}</span>
        <span className="type-meta">{t('missingParts.notInLibrary')}</span>
      </span>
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

/** Three or more missing parts in a row, folded, with "Show N" to list them (B21). */
export function MissingRunRow({ titles, onOpen }: MissingRunRowProps) {
  const { t } = useTranslation('reading');
  const first = titles[0] ?? '';
  const last = titles[titles.length - 1] ?? '';
  const count = titles.length;
  return (
    <li data-missing-run className={`${rowClasses} items-center`}>
      <ActionIcon name="missing" size={20} className="shrink-0" />
      <span className="flex min-w-0 flex-1 flex-col gap-1">
        <span className="type-body leading-5 font-semibold break-words">
          {t('missingParts.runTitle', { first, last })}
        </span>
        <span className="type-meta">{t('missingParts.runCount', { count })}</span>
      </span>
      {/* The name starts with the visible "Show 7" (WCAG 2.5.3) and names the run, so it is clear
          out of context (WCAG 2.4.4). */}
      <button
        type="button"
        onClick={onOpen}
        aria-label={t('missingParts.showRunLabel', { count, first, last })}
        className="inline-flex min-h-11 shrink-0 items-center px-2 type-label font-semibold text-link underline underline-offset-2 hover:text-link-hover"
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

/** "Show missing parts" with its hint under it (B21, B22). */
export function MissingPartsSwitch({ isOn, onToggle }: MissingPartsSwitchProps) {
  const { t } = useTranslation('reading');
  const hintId = useId();
  return (
    <div className="flex items-center justify-between gap-4">
      <span className="flex min-w-0 flex-col gap-1">
        <span className="type-label font-semibold text-ink-heading">
          {t('missingParts.switchLabel')}
        </span>
        <span id={hintId} className="type-meta text-ink-muted">
          {t('missingParts.switchHint')}
        </span>
      </span>
      <Switch
        label={t('missingParts.switchLabel')}
        isOn={isOn}
        onToggle={onToggle}
        describedBy={hintId}
      />
    </div>
  );
}
