/**
 * PremiumNote: the one note a free account meets at a premium feature or a limit, once premium
 * closes (story PREMIUM-1; board E44, class pm-note).
 *
 * One shape everywhere: the Premium label, one sentence naming the limit or the feature, an
 * optional second line (such as "Everything you already made stays"), and "What premium adds". It
 * shows right under the button that was pressed, never over the writer's work, and buttons stay
 * pressable (design books item 9). No blurred charts, no made-up numbers. While premium is open to
 * all it never shows; PremiumTestNotice does instead.
 * Who shows it: FreeLimitNotice now; the series Atlas, the Atlas download and Story stats once
 * premium closes. What it calls: nothing.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';

import { usePremiumTranslation } from '../registerPremiumTranslations';

import { premiumHelpPath } from './PremiumTestNotice';

/** What the note says. */
interface PremiumNoteProps {
  /** The one sentence naming the limit or the feature, already translated. */
  sentence: string;
  /** An optional quieter line under it, already translated. */
  detail?: string;
}

/**
 * Renders the note.
 *
 * @returns the note, as a note for screen readers
 */
export function PremiumNote({ sentence, detail }: PremiumNoteProps) {
  const { t } = usePremiumTranslation();
  return (
    <div
      role="note"
      data-testid="premium-note"
      className="flex flex-col gap-2 rounded-card border border-border bg-surface px-4 py-4"
    >
      <span className="inline-flex items-center gap-2 type-meta font-semibold text-link">
        <ActionIcon name="star" size={16} />
        {t('label')}
      </span>
      <p className="m-0 type-body text-ink">{sentence}</p>
      {detail !== undefined && <p className="m-0 type-meta text-ink-muted">{detail}</p>}
      <Link
        to={premiumHelpPath}
        className="w-fit type-label font-semibold text-ink-heading underline"
      >
        {t('whatPremiumAdds')}
      </Link>
    </div>
  );
}
